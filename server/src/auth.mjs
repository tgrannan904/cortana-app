import { constants, mkdirSync, lstatSync, openSync, closeSync, readFileSync, writeFileSync,
  fsyncSync, renameSync, unlinkSync } from 'node:fs';
import { join } from 'node:path';
import { createHash, timingSafeEqual, randomUUID } from 'node:crypto';

export function privateDirectory(directory) {
  mkdirSync(directory, { recursive: true, mode: 0o700 });
  const info = lstatSync(directory);
  if (!info.isDirectory() || info.isSymbolicLink() || (info.mode & 0o077) !== 0 || info.uid !== process.getuid()) {
    throw new Error('Unsafe state directory');
  }
}

export function readPrivate(path) {
  const fd = openSync(path, constants.O_RDONLY | constants.O_NOFOLLOW);
  try {
    const info = lstatSync(path);
    if (!info.isFile() || (info.mode & 0o077) !== 0 || info.uid !== process.getuid() || info.size > 65536) {
      throw new Error('Unsafe credential file');
    }
    return JSON.parse(readFileSync(fd, 'utf8'));
  } finally { closeSync(fd); }
}

function persist(path, value, directory) {
  const temporary = `${path}.${randomUUID()}.tmp`;
  const fd = openSync(temporary, 'wx', 0o600);
  try {
    writeFileSync(fd, JSON.stringify(value));
    fsyncSync(fd);
  } finally { closeSync(fd); }
  try {
    renameSync(temporary, path);
    const parent = openSync(directory, constants.O_RDONLY);
    try { fsyncSync(parent); } finally { closeSync(parent); }
  } finally {
    try { unlinkSync(temporary); } catch (error) { if (error.code !== 'ENOENT') throw error; }
  }
}

const digest = token => createHash('sha256').update(token).digest();
export class Credentials {
  constructor(directory, owner) {
    if (typeof owner !== 'string' || !owner || owner.length > 128) throw new Error('Fixed owner required');
    privateDirectory(directory);
    this.directory = directory;
    this.path = join(directory, 'credentials.json');
    this.owner = owner;
    try { this.read(); } catch (error) {
      if (error.code !== 'ENOENT') throw error;
      persist(this.path, { owner, credentials: [] }, directory);
    }
  }
  read() {
    const value = readPrivate(this.path);
    if (value.owner !== this.owner || !Array.isArray(value.credentials) || value.credentials.length > 100 ||
        value.credentials.some(hash => typeof hash !== 'string' || !/^[a-f0-9]{64}$/.test(hash))) {
      throw new Error('Invalid owner or credential records');
    }
    return value;
  }
  enroll(token) {
    if (typeof token !== 'string' || !/^[A-Za-z0-9_-]{43}$/.test(token)) throw new Error('Use a 32-byte random app credential');
    const value = this.read();
    const hash = digest(token).toString('hex');
    if (!value.credentials.includes(hash)) value.credentials.push(hash);
    if (value.credentials.length > 100) throw new Error('Credential bound exceeded');
    persist(this.path, value, this.directory);
  }
  revoke(token) {
    const value = this.read();
    value.credentials = value.credentials.filter(hash => hash !== digest(token).toString('hex'));
    persist(this.path, value, this.directory);
  }
  authenticate(token) {
    if (typeof token !== 'string' || !/^[A-Za-z0-9_-]{43}$/.test(token)) return null;
    const candidate = digest(token);
    let valid = false;
    for (const hash of this.read().credentials) valid = timingSafeEqual(candidate, Buffer.from(hash, 'hex')) || valid;
    return valid ? this.owner : null;
  }
}
