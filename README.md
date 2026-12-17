# MacHub

One small, free home for my Mac utilities: see which are installed and running, start or stop them, and change their settings — all in one window.

Apps today: **Clipboard History**, **OpenTab**, **Reverse Scroll**, **OpenNotch**, **OpenVault**, **OpenMixer**, **OpenSensors**.

No network, no telemetry, no ads, no paid features. Turkish or English, following the macOS language.

## Build

```bash
./scripts/build.sh            # dist/MacHub.app
./scripts/build.sh --install  # also copies to /Applications
```

Requires macOS 14+ and Swift 6 (Command Line Tools are enough).

## How it talks to the apps

1. MacHub writes a setting into the app's own UserDefaults domain (its bundle id), e.g. `defaults write app.clipboardhistory maxItems 200`.
2. It then posts the distributed notification `com.bilalgoksui.MacHub.settingsChanged` with the bundle id as the object.
3. The app (via its `HubLink.swift`) reloads its settings and applies them live.
4. At launch the app writes `hub.protocol = 1` and `launchAtLogin` (its real login-item state). When MacHub flips `launchAtLogin`, the app registers or unregisters itself — only the app itself can do that.

Older app versions without `HubLink.swift` still pick up the new values on their next launch.

## Adding a new app

1. Copy `HubLink.swift` from any of the apps, call `HubLink.start { reloadSettings() }` at launch and `HubLink.reportLaunchAtLogin()` after the app changes its own login item.
2. Add a `HubApp` entry to `Sources/MacHub/Catalog.swift` with its bundle id, path and settings.

## License

MIT
