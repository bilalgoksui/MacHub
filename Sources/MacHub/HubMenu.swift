import SwiftUI

/// MacHub's single menu bar icon: quick on/off per app, quick toggles, open the window.
struct HubMenu: View {
    @EnvironmentObject private var store: HubStore
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        let installed = Catalog.apps.filter(store.isInstalled)

        ForEach(installed) { app in
            Toggle(app.name, isOn: Binding(get: { store.isRunning(app) }, set: { store.setRunning(app, $0) }))
        }

        Divider()

        Menu(L10n.t("Quick settings", "Hızlı ayarlar")) {
            ForEach(installed) { app in
                Menu(app.name) {
                    ForEach(app.settings) { setting in
                        if case let .toggle(fallback) = setting.kind {
                            Toggle(setting.title, isOn: Binding(
                                get: { store.bool(app, setting.key, default: fallback) },
                                set: { store.set(app, setting.key, $0) }
                            ))
                        }
                    }
                }
            }
        }

        Divider()

        Button(L10n.t("Open MacHub…", "MacHub'ı aç…")) {
            openWindow(id: "hub")
            NSApp.activate(ignoringOtherApps: true)
        }
        .keyboardShortcut(",")

        Button(L10n.t("Quit MacHub", "MacHub'dan çık")) {
            NSApp.terminate(nil)
        }
        .keyboardShortcut("q")
    }
}
