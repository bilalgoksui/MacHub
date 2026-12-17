import SwiftUI

enum L10n {
    static let turkish = Locale.autoupdatingCurrent.language.languageCode?.identifier == "tr"

    static func t(_ en: String, _ tr: String) -> String {
        turkish ? tr : en
    }
}

/// Hub protocol shared with every app (see README):
/// - The hub writes settings into the app's own UserDefaults domain (its bundle id),
///   then posts `settingsChanged` with `object = bundle id`.
/// - The app reloads its settings from UserDefaults when it gets that notification.
/// - On launch the app writes `hub.protocol = 1` and `launchAtLogin` (its real login-item state).
///   When the hub changes `launchAtLogin`, the app registers/unregisters itself.
enum HubProtocol {
    static let settingsChanged = Notification.Name("com.bilalgoksui.MacHub.settingsChanged")
    static let versionKey = "hub.protocol"
    static let launchAtLoginKey = "launchAtLogin"
    /// Apps hide their own menu bar icon when this is false (MacHub shows one for all).
    static let menuBarIconKey = "showMenuBarIcon"
}

struct HubSetting: Identifiable {
    enum Kind {
        case toggle(default: Bool)
        /// Numeric value: typed by hand, stepped, or picked from `presets`; always clamped to `range`.
        case number(default: Double, presets: [Double], unit: String, isInteger: Bool, range: ClosedRange<Double>, step: Double)
    }

    let key: String
    let title: String
    let kind: Kind
    var id: String { key }
}

struct HubApp: Identifiable {
    let bundleID: String
    let name: String
    let path: String
    let blurb: String
    let icon: AppIcon
    let settings: [HubSetting]
    /// False for apps without a menu bar icon (MacHub leaves `showMenuBarIcon` alone).
    var hasMenuBarIcon = true
    var id: String { bundleID }
}

/// Add every new app here.
enum Catalog {
    static let apps: [HubApp] = [
        HubApp(
            bundleID: "app.clipboardhistory",
            name: "Clipboard History",
            path: "/Applications/Clipboard History.app",
            blurb: L10n.t("Everything you copy, one ⇧⌘V away", "Kopyaladığın her şey ⇧⌘V ile elinin altında"),
            icon: .clipboard,
            settings: [
                HubSetting(
                    key: "maxItems",
                    title: L10n.t("History size", "Geçmiş boyutu"),
                    kind: .number(default: 400, presets: [50, 100, 200, 400], unit: "", isInteger: true, range: 10...5000, step: 10)
                ),
                HubSetting(
                    key: "logEnabled",
                    title: L10n.t("Keep a copy log", "Kopyalama günlüğü tut"),
                    kind: .toggle(default: true)
                ),
                HubSetting(
                    key: "logMaxMB",
                    title: L10n.t("Copy log size", "Günlük boyutu"),
                    kind: .number(default: 5, presets: [2, 5, 10, 25], unit: "MB", isInteger: true, range: 1...100, step: 1)
                ),
                HubSetting(
                    key: "copyScreenshots",
                    title: L10n.t("Copy screenshots to clipboard", "Ekran görüntülerini panoya kopyala"),
                    kind: .toggle(default: true)
                ),
            ]
        ),
        HubApp(
            bundleID: "com.bilalgoksui.OpenTab",
            name: "OpenTab",
            path: "/Applications/OpenTab.app",
            blurb: L10n.t("Windows-style ⌥⇥ window switcher", "Windows tarzı ⌥⇥ pencere geçişi"),
            icon: .windows,
            settings: [
                HubSetting(
                    key: "includeMinimized",
                    title: L10n.t("Include minimized windows", "Küçültülmüş pencereleri göster"),
                    kind: .toggle(default: true)
                ),
                HubSetting(
                    key: "currentDisplayOnly",
                    title: L10n.t("Current display only", "Sadece bu ekran"),
                    kind: .toggle(default: false)
                ),
            ]
        ),
        HubApp(
            bundleID: "app.reversescroll",
            name: "Reverse Scroll",
            path: "/Applications/Reverse Scroll.app",
            blurb: L10n.t("Reverses the mouse wheel, leaves the trackpad alone", "Fare tekerini ters çevirir, trackpad'e dokunmaz"),
            icon: .mouse,
            settings: [
                HubSetting(
                    key: "enabled",
                    title: L10n.t("Reverse mouse scrolling", "Fare kaydırmasını ters çevir"),
                    kind: .toggle(default: true)
                ),
                HubSetting(
                    key: "reverseHorizontal",
                    title: L10n.t("Reverse horizontal too", "Yatay kaydırmayı da çevir"),
                    kind: .toggle(default: false)
                ),
            ]
        ),
        HubApp(
            bundleID: "com.bilalgoksui.OpenNotch",
            name: "OpenNotch",
            path: "/Applications/OpenNotch.app",
            blurb: L10n.t("A little island around the notch", "Çentiğin etrafında küçük bir ada"),
            icon: .notch,
            settings: [
                HubSetting(
                    key: "expandOnHover",
                    title: L10n.t("Expand on hover", "Üzerine gelince aç"),
                    kind: .toggle(default: true)
                ),
                HubSetting(
                    key: "collapseDelayMs",
                    title: L10n.t("Close delay", "Kapanma gecikmesi"),
                    kind: .number(default: 200, presets: [200, 500, 1000, 2000], unit: "ms", isInteger: false, range: 0...10000, step: 50)
                ),
            ]
        ),
        HubApp(
            bundleID: "com.bilalgoksui.OpenVault",
            name: "OpenVault",
            path: "/Applications/OpenVault.app",
            blurb: L10n.t("Your passwords, encrypted, only on this Mac", "Şifrelerin, şifreli ve yalnızca bu Mac'te"),
            icon: .vault,
            settings: [
                HubSetting(
                    key: "autoLockMinutes",
                    title: L10n.t("Auto-lock after idle", "Boşta kalınca kilitle"),
                    kind: .number(default: 5, presets: [1, 5, 15, 60], unit: L10n.t("min", "dk"), isInteger: true, range: 1...240, step: 1)
                ),
                HubSetting(
                    key: "clipboardClearSeconds",
                    title: L10n.t("Clear copied password after", "Kopyalanan şifreyi sil"),
                    kind: .number(default: 30, presets: [10, 30, 60, 120], unit: L10n.t("sec", "sn"), isInteger: true, range: 5...600, step: 5)
                ),
            ],
            hasMenuBarIcon: false
        ),
        HubApp(
            bundleID: "com.bilalgoksui.OpenMixer",
            name: "OpenMixer",
            path: "/Applications/OpenMixer.app",
            blurb: L10n.t("Volume and output device for each app", "Her uygulamaya ayrı ses ve çıkış cihazı"),
            icon: .mixer,
            settings: [
                HubSetting(
                    key: "rememberSettings",
                    title: L10n.t("Remember per-app settings", "Uygulama ayarlarını hatırla"),
                    kind: .toggle(default: true)
                ),
            ],
            hasMenuBarIcon: false
        ),
        HubApp(
            bundleID: "com.bilalgoksui.OpenSensors",
            name: "OpenSensors",
            path: "/Applications/OpenSensors.app",
            blurb: L10n.t("Your Mac's temperatures, power and battery", "Mac'inin ısısı, gücü ve bataryası"),
            icon: .sensors,
            settings: [
                HubSetting(
                    key: "refreshSeconds",
                    title: L10n.t("Refresh every", "Yenileme sıklığı"),
                    kind: .number(default: 2, presets: [1, 2, 5, 10], unit: L10n.t("sec", "sn"), isInteger: true, range: 1...60, step: 1)
                ),
            ],
            hasMenuBarIcon: false
        ),
    ]
}
