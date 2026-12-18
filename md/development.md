# Local development verification

Task: T1. Initial simulator-environment verification complete; physical-device/signing follow-ups remain open. Observed during the approved implementation kickoff on December 17, 2026.

## Verified local environment

| Item | Observation |
|---|---|
| Repository | Greenfield; no existing iOS project, server source or application test/build configuration in this checkout |
| Host | Apple Silicon Mac Studio; macOS 15.7.4, build 24G517 |
| Selected developer directory | `/Applications/Xcode.app/Contents/Developer` |
| Xcode | 26.3, build 17C529 |
| Swift | Apple Swift 6.2.4; arm64 host target |
| Device SDK | iOS 26.2 |
| Simulator SDK | iOS Simulator 26.2 |
| Available iPhone simulator | iPhone 17 Pro, currently shut down; UDID `7DDBD546-EDA3-409A-844E-CAA646927383` |
| Installed simulator runtime | iOS 26.3.1, build 23D8133, available; runtime identifier `com.apple.CoreSimulator.SimRuntime.iOS-26-3` |
| Physical device inventory | No physical iPhone returned by `xcdevice` or CoreDevice |
| Code-signing identities | `security find-identity -v -p codesigning` returned zero valid identities, including when run outside the sandbox |
| Provisioning profiles | Neither of the two conventional per-user provisioning-profile directories was present |
| Project generator | No `xcodegen` executable found on PATH; no generator installed as part of this check |

Simulator SDK and installed runtime versions differ; both are recorded as observed rather than silently treated as the same version. T3 must prove that the actual project builds and launches on this destination. Inventory availability alone is not a successful app build or launch.

No simulator boot, app installation, signing changes, dependency installation, or production modification occurred during T1.

## Verification commands actually used

```sh
xcode-select -p
xcodebuild -version
xcodebuild -showsdks
sw_vers
swift --version
xcrun simctl list devices available --json
xcrun simctl list runtimes --json
xcrun xcdevice list --timeout 5
xcrun devicectl list devices --timeout 10 --json-output /private/tmp/cortana-devices.json
security find-identity -v -p codesigning
command -v xcodegen
```

Also checked for profile-file presence, without opening profile contents, under:

- `~/Library/MobileDevice/Provisioning Profiles`
- `~/Library/Developer/Xcode/UserData/Provisioning Profiles`

Sandboxed CoreSimulator queries failed with XPC/log access errors; approved execution outside the sandbox returned the runtime/device inventory successfully. Those initial errors are not evidence that the installed simulator is broken. CoreDevice reported zero physical devices. The final inventories and identity check above reflect the outside-sandbox results.

Application tests run: none. There is no app or test target yet; the checks above verify the environment, not application behavior.

## Device-only follow-ups

Before physical deployment, connect/pair the actual owner iPhone and verify its installed OS, supported developer connection, actual team and available provisioning profile. Verify the real profile's expiration and renewal/install requirements; do not invent a signing lifecycle or infer the absence of Developer Program membership from an empty local identity list.

The final phone deployment target, team and bundle identifier remain unselected. Simulator mock development is authorized to proceed using the verified local SDK/runtime, without fabricating production signing values. Use unsigned simulator builds where appropriate and validate actual project commands in T3.

## Next task

T2: define the mockable asynchronous app contract, including authenticated lookup by the original client request identity when acknowledgement is lost. T3 then establishes the minimal simulator shell and actual project build/test commands. Present that shell for owner visual-design review before expanding its visual design; discovery/server work can continue independently.
