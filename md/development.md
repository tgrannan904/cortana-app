# Local development verification

Task: T1/T3. Initial environment verification complete; the owner subsequently confirmed successful physical-iPhone installation/testing, working signing, and resolution of the Apple Developer Program agreement issue. Observed during the approved implementation kickoff on December 17, 2026.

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

## Owner-confirmed physical-device verification

The owner reports successful installation and testing on the physical iPhone, working signing, and resolution of the Apple Developer Program agreement issue. The owner also approved the native shell and visual design and authorized T4–T7 through checkpoint C3.

Evidence provenance: owner confirmation, not a new agent-run physical-device test. Preserve the existing project signing settings. Exact phone OS/model, profile expiry/renewal details and precise device test counts were not supplied; do not invent them or repeat setup that already succeeded. Earlier inventory observations below describe the earlier simulator-only checkpoint, not a current signing failure.

## T2/T3 build increment

The initial native project now exists at `ios/Cortana.xcodeproj`, with shared scheme `Cortana`, app source in `ios/Cortana`, XCTest unit tests in `ios/CortanaTests`, and native UI tests in `ios/CortanaUITests`. No third-party runtime/test dependency or project generator was installed. The app injects only `MockAppTransport`; `server/` has not been created.

The project deployment target is **26.2**. The existing bundle ID **`local.cortana.preview`** and owner-configured signing team are preserved; physical installation/signing are now owner-verified. Tests/builds use `CODE_SIGNING_ALLOWED=NO` and were verified on the installed iOS 26.3.1 simulator.

### Exact verification commands

Full restored-source regression command (12 tests, no skips):

```sh
xcodebuild -quiet -project ios/Cortana.xcodeproj -scheme Cortana -destination 'platform=iOS Simulator,id=7DDBD546-EDA3-409A-844E-CAA646927383' -derivedDataPath /private/tmp/cortana-derived -resultBundlePath /private/tmp/cortana-t3-restored-green.xcresult CODE_SIGNING_ALLOWED=NO test
```

For repeat runs choose a new result-bundle path, or omit `-resultBundlePath` to let Xcode manage the result location. Xcode refuses to overwrite an existing result bundle. To focus tests, add `-only-testing:CortanaTests` or `-only-testing:CortanaUITests` before `test`.

Unsigned Release simulator build:

```sh
xcodebuild -quiet -project ios/Cortana.xcodeproj -scheme Cortana -configuration Release -destination 'platform=iOS Simulator,id=7DDBD546-EDA3-409A-844E-CAA646927383' -derivedDataPath /private/tmp/cortana-derived CODE_SIGNING_ALLOWED=NO build
```

Install and launch that local build after the named simulator is booted:

```sh
xcrun simctl bootstatus 7DDBD546-EDA3-409A-844E-CAA646927383 -b
xcrun simctl install 7DDBD546-EDA3-409A-844E-CAA646927383 /private/tmp/cortana-derived/Build/Products/Release-iphonesimulator/Cortana.app
xcrun simctl launch 7DDBD546-EDA3-409A-844E-CAA646927383 local.cortana.preview
```

If shut down, first use `xcrun simctl boot 7DDBD546-EDA3-409A-844E-CAA646927383`. Simulator service/build commands require the environment's approved outside-sandbox access; do not interpret sandbox XPC errors as simulator defects or relax production policy.

Inspect the local test summary:

```sh
xcrun xcresulttool get test-results summary --path /private/tmp/cortana-t3-restored-green.xcresult
```

The result reader also needs outside-sandbox access here because it maintains a result-report cache. Results/screenshots and the RED/GREEN record are summarized in [T3 visual review](t3-review.md). No server run/test command exists yet.

## Current build phase

The owner approved the native shell/visual design and successful physical-device testing. Continue T4–T7 with mandatory tests first, incremental local commits, and no production changes. Stop at checkpoint C3. Later physical-device checks of newly added functionality remain separate from the accepted T3 installation evidence.
