# LarkBar

macOS menu bar app (SwiftUI, Swift 6, macOS 14+) that controls Hollyland Lark wireless mic
receivers over USB HID. Public repo: github.com/rajatkapoor/larkbar. Updates ship through Sparkle.

## Layout

- `LarkBar/Devices/`: the HID transport (`HollylandHID.swift`), the wire protocol
  (`LarkProtocol.swift`), settings and status parsing (`ReceiverStatus.swift`), known receivers
  (`LarkModel.swift`), and the voice level meter.
- `LarkBar/Store/ReceiverStore.swift`: the app's state, kept fresh by plug notifications and
  polling (2s while the menu is open, 30s otherwise).
- `LarkBar/Views/`, `LarkBar/App/`: menu UI, menu bar label, Sparkle updater.
- `LarkBarTests/`: Swift Testing. Protocol changes need a test built from a captured reply.

## Build and test

```sh
xcodebuild -project LarkBar.xcodeproj -scheme LarkBar -configuration Debug \
  -derivedDataPath build/DerivedData test
```

The Xcode project is generated from `project.yml` with XcodeGen and committed. After adding or
removing files, run `xcodegen generate` and commit the project too.

## Hardware notes

- Device I/O blocks: call `HollylandHID` off the main thread. Plug/unplug callbacks arrive on the
  main run loop.
- Enumerate devices from the IORegistry, not `IOHIDManagerCopyDevices`. The manager's cached set
  holds dead handles after a replug. The manager is only used for plug notifications.
- Only the HID interface is touched, so the mics' audio keeps working while LarkBar polls.

## Releasing

Follow [RELEASING.md](RELEASING.md). In short: bump `MARKETING_VERSION` and
`CURRENT_PROJECT_VERSION` (+1) in `project.yml`, run `xcodegen generate`, write
`release-notes/<version>.md`, commit as "Release <version>: <summary>", then run
`scripts/release.sh --publish`. It notarizes, signs the zip for Sparkle, writes `appcast.xml`,
pushes, and creates the GitHub release. Installed copies are offered whatever the latest release's
`appcast.xml` points to. Never generate a new Sparkle key.
Machine-specific release values (signing certificate, notary profile) live in
`RELEASING.local.md` when it exists; it is excluded from git, so never commit or quote it publicly.

Commits go straight to `main`. Don't bump versions, release or push unless the user asks.
