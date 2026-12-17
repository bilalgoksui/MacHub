import AppKit
import SwiftUI

@main
struct MacHubApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        // MacHub's own two settings live in the standard Settings window (⌘,).
        Settings {
            HubSettings()
                .environmentObject(delegate.store)
        }
    }
}

/// Owns the hub window and the single menu bar icon.
/// Left click opens the window; right click shows "Open MacHub" and "Quit".
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let snapshot = ProcessInfo.processInfo.environment["MACHUB_SNAPSHOT"] != nil
    lazy var store = HubStore(applyIcons: !snapshot)
    private var window: NSWindow?
    private var statusItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        if snapshot {
            NSApp.setActivationPolicy(.prohibited)
            Snapshot.runIfRequested(store: store)
            return
        }
        setUpStatusItem()
        showWindow()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showWindow()
        return false
    }

    @objc func showWindow() {
        if window == nil {
            let host = NSHostingController(rootView: HubView().environmentObject(store))
            host.sizingOptions = [.preferredContentSize]
            let window = NSWindow(contentViewController: host)
            window.title = "MacHub"
            window.styleMask = [.titled, .closable, .miniaturizable, .fullSizeContentView]
            window.titlebarAppearsTransparent = true
            window.appearance = NSAppearance(named: .darkAqua)
            window.backgroundColor = NSColor(hex: 0x161617)
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }
        store.refreshRunning()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    private func setUpStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let image = NSImage(systemSymbolName: "house", accessibilityDescription: "MacHub")
        image?.isTemplate = true
        item.button?.image = image
        item.button?.target = self
        item.button?.action = #selector(statusItemClicked(_:))
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        statusItem = item
    }

    @objc private func statusItemClicked(_ sender: NSStatusBarButton) {
        let event = NSApp.currentEvent
        let wantsMenu = event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true
        guard wantsMenu, let statusItem else {
            showWindow()
            return
        }
        let menu = NSMenu()
        let open = NSMenuItem(title: L10n.t("Open MacHub", "MacHub'ı aç"), action: #selector(showWindow), keyEquivalent: "")
        open.target = self
        menu.addItem(open)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: L10n.t("Quit", "Çık"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }
}

// MARK: - Window

struct HubView: View {
    @EnvironmentObject private var store: HubStore
    // MACHUB_SELECT picks the selected card for snapshots.
    @State private var selected: String? = ProcessInfo.processInfo.environment["MACHUB_SELECT"] ?? Catalog.apps.first?.id

    private let columns = 3
    static let cardSize = CGSize(width: 170, height: 136)

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                let slots = Catalog.apps.count + 1 // + "New app" placeholder
                ForEach(Array(stride(from: 0, to: slots, by: columns)), id: \.self) { start in
                    GridRow {
                        ForEach(start..<start + columns, id: \.self) { index in
                            if index < Catalog.apps.count {
                                card(Catalog.apps[index])
                            } else if index == Catalog.apps.count {
                                NewAppCard()
                            } else {
                                Color.clear.frame(width: Self.cardSize.width, height: Self.cardSize.height)
                            }
                        }
                    }
                }
            }
            if let app = Catalog.apps.first(where: { $0.id == selected }) {
                DetailPanel(app: app).id(app.id)
            }
        }
        .padding(18)
        .fixedSize()
        .background(Theme.background)
        .foregroundStyle(Theme.text)
        .preferredColorScheme(.dark)
    }

    private func card(_ app: HubApp) -> some View {
        AppCard(app: app, selected: selected == app.id)
            .onTapGesture {
                selected = selected == app.id ? nil : app.id
            }
    }
}

/// Big, nearly square card: icon tile top-left, name / live info / status bottom-left.
struct AppCard: View {
    @EnvironmentObject private var store: HubStore
    let app: HubApp
    let selected: Bool

    var body: some View {
        let installed = store.isInstalled(app)
        let running = store.isRunning(app)

        VStack(alignment: .leading, spacing: 0) {
            LineIcon(icon: app.icon, color: selected ? Theme.text : Theme.stroke)
                .frame(width: 46, height: 46)
                .background(Theme.tile, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            Spacer(minLength: 0)
            Text(app.name)
                .font(.system(size: 14, weight: .medium))
                .lineLimit(1)
            Text(store.info(app))
                .font(.system(size: 11))
                .foregroundStyle(Theme.muted)
                .lineLimit(1)
                .padding(.top, 2)
            Group {
                if !installed {
                    Text(L10n.t("Not installed", "Kurulu değil")).foregroundStyle(Theme.muted)
                } else if running {
                    Text("● " + L10n.t("On", "Açık")).foregroundStyle(Theme.text)
                } else {
                    Text("○ " + L10n.t("Off", "Kapalı")).foregroundStyle(Theme.muted)
                }
            }
            .font(.system(size: 11))
            .padding(.top, 6)
        }
        .padding(14)
        .frame(width: HubView.cardSize.width, height: HubView.cardSize.height, alignment: .leading)
        .card(stroke: selected ? Theme.text : Theme.border, lineWidth: selected ? 1.5 : 1)
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

/// Dashed placeholder for the next app.
struct NewAppCard: View {
    var body: some View {
        Text("+ " + L10n.t("New app", "Yeni uygulama"))
            .font(.system(size: 13))
            .foregroundStyle(Theme.muted)
            .frame(width: HubView.cardSize.width, height: HubView.cardSize.height)
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Theme.border, style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
            )
    }
}

/// The selected app's settings, under the grid in the same window.
struct DetailPanel: View {
    @EnvironmentObject private var store: HubStore
    let app: HubApp

    var body: some View {
        let installed = store.isInstalled(app)
        let running = store.isRunning(app)

        VStack(spacing: 0) {
            HStack {
                Text(app.name).font(.system(size: 14, weight: .medium))
                Spacer()
                if installed {
                    OnOffControl(isOn: running) { store.setRunning(app, $0) }
                }
            }
            .padding(.bottom, 10)

            if installed {
                ForEach(app.settings) { setting in
                    Hairline()
                    SettingRow(app: app, setting: setting)
                }
                Hairline()
                LoginRow(app: app, running: running)
                if !store.speaksHub(app) {
                    Hairline()
                    Text(L10n.t("This version applies changes on its next launch.", "Bu sürüm değişiklikleri bir sonraki açılışta uygular."))
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 10)
                }
            } else {
                Hairline()
                Text(L10n.t("Not in Applications yet.", "Henüz Uygulamalar klasöründe yok."))
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 10)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .card()
    }
}

struct Hairline: View {
    var body: some View {
        Rectangle().fill(Theme.hairline).frame(height: 1)
    }
}

struct SettingRow: View {
    @EnvironmentObject private var store: HubStore
    let app: HubApp
    let setting: HubSetting

    var body: some View {
        HStack {
            Text(setting.title)
            Spacer()
            switch setting.kind {
            case let .toggle(fallback):
                OnOffControl(isOn: store.bool(app, setting.key, default: fallback)) {
                    store.set(app, setting.key, $0)
                }
            case let .number(fallback, _, unit, isInteger, range, _):
                NumberField(
                    value: store.number(app, setting.key, default: fallback),
                    unit: unit,
                    isInteger: isInteger,
                    range: range,
                    set: { store.set(app, setting.key, isInteger ? Int($0) as Any : $0 as Any) }
                )
            }
        }
        .font(.system(size: 13))
        .padding(.vertical, 9)
    }
}

/// Small bordered field you type into. Commits on Return or focus loss; always clamped to `range`.
struct NumberField: View {
    let value: Double
    let unit: String
    let isInteger: Bool
    let range: ClosedRange<Double>
    let set: (Double) -> Void

    @State private var draft = ""
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 6) {
            TextField("", text: $draft)
                .textFieldStyle(.plain)
                .multilineTextAlignment(.trailing)
                .font(.system(size: 12).monospacedDigit())
                .frame(width: 46)
                .focused($focused)
                .onSubmit(commit)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(focused ? Theme.text.opacity(0.6) : Theme.border, lineWidth: 1)
                )
                .help("\(Self.text(range.lowerBound))–\(Self.text(range.upperBound))\(unit.isEmpty ? "" : " " + unit)")
            if !unit.isEmpty {
                Text(unit)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.muted)
            }
        }
        .onAppear { draft = Self.text(value) }
        .onChange(of: value) { _, new in
            if !focused { draft = Self.text(new) }
        }
        .onChange(of: focused) { _, isFocused in
            if !isFocused { commit() }
        }
    }

    private func commit() {
        let cleaned = draft.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard let typed = Double(cleaned), typed.isFinite else {
            draft = Self.text(value)
            return
        }
        let clamped = min(max(isInteger ? typed.rounded() : typed, range.lowerBound), range.upperBound)
        if clamped != value { set(clamped) }
        draft = Self.text(clamped)
    }

    private static func text(_ number: Double) -> String {
        String(Int(number.rounded()))
    }
}

struct LoginRow: View {
    @EnvironmentObject private var store: HubStore
    let app: HubApp
    let running: Bool

    var body: some View {
        let speaks = store.speaksHub(app)
        let live = running && speaks
        HStack {
            VStack(alignment: .leading, spacing: 1) {
                Text(L10n.t("Launch at login", "Girişte otomatik başlat"))
                if speaks && !running {
                    Text(L10n.t("Change it while the app is running", "Uygulama açıkken değiştirilebilir"))
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.muted)
                }
            }
            Spacer()
            OnOffControl(isOn: store.bool(app, HubProtocol.launchAtLoginKey, default: false)) {
                store.set(app, HubProtocol.launchAtLoginKey, $0)
            }
            .disabled(!live)
            .opacity(live ? 1 : 0.5)
        }
        .font(.system(size: 13))
        .padding(.top, 9)
    }
}

/// MacHub's own settings (Settings window, ⌘,).
struct HubSettings: View {
    @EnvironmentObject private var store: HubStore

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text(L10n.t("Show each app's own menu bar icon", "Her uygulamanın kendi menü çubuğu simgesi"))
                    Text(L10n.t("Off: MacHub's single icon stands in for all", "Kapalıyken yalnız MacHub'ın simgesi görünür"))
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.muted)
                }
                Spacer()
                OnOffControl(isOn: store.showAppMenuBarIcons) { store.showAppMenuBarIcons = $0 }
            }
            .padding(.bottom, 9)
            Hairline()
            HStack {
                Text(L10n.t("Launch MacHub at login", "MacHub'ı girişte başlat"))
                Spacer()
                OnOffControl(isOn: store.launchesAtLogin) { store.launchesAtLogin = $0 }
            }
            .padding(.top, 9)
        }
        .font(.system(size: 13))
        .padding(14)
        .card()
        .padding(18)
        .frame(width: 470)
        .background(Theme.background)
        .foregroundStyle(Theme.text)
        .preferredColorScheme(.dark)
    }
}

// MARK: - Live one-line info on each card

extension HubStore {
    func info(_ app: HubApp) -> String {
        _ = tick
        switch app.icon {
        case .clipboard:
            let limit = Int(number(app, "maxItems", default: 400))
            let file = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("ClipboardHistory/items.json")
            let count = (try? Data(contentsOf: file))
                .flatMap { try? JSONSerialization.jsonObject(with: $0) as? [Any] }?.count ?? 0
            return L10n.t("\(count) / \(limit) items", "\(count) / \(limit) kayıt")
        case .windows:
            let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
            let windows = list.filter { ($0[kCGWindowLayer as String] as? Int) == 0 }.count
            return L10n.t("⌥⇥ · \(windows) windows", "⌥⇥ · \(windows) pencere")
        case .mouse:
            return bool(app, "enabled", default: true)
                ? L10n.t("Mouse reversed · trackpad normal", "Fare ters · trackpad normal")
                : L10n.t("Mouse normal · trackpad normal", "Fare normal · trackpad normal")
        case .notch:
            return L10n.t("Music and shelf at the notch", "Çentikte müzik ve raf")
        case .vault:
            let minutes = Int(number(app, "autoLockMinutes", default: 5))
            return L10n.t("Encrypted · locks after \(minutes) min", "Şifreli · \(minutes) dk'da kilit")
        case .mixer:
            return L10n.t("Per-app volume and output", "Uygulama başına ses ve çıkış")
        case .sensors:
            return L10n.t("Temperatures, power and battery", "Isı, güç ve batarya")
        }
    }
}
