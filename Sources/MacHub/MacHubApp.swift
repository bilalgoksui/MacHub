import SwiftUI

@main
struct MacHubApp: App {
    @StateObject private var store: HubStore

    init() {
        let snapshot = ProcessInfo.processInfo.environment["MACHUB_SNAPSHOT"] != nil
        _store = StateObject(wrappedValue: HubStore(applyIcons: !snapshot))
        if snapshot {
            NSApplication.shared.setActivationPolicy(.prohibited)
            DispatchQueue.main.async { Snapshot.runIfRequested(store: HubStore(applyIcons: false)) }
        }
    }

    var body: some Scene {
        Window("MacHub", id: "hub") {
            HubView()
                .environmentObject(store)
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                    store.refreshRunning()
                }
        }
        .windowResizability(.contentSize)

        MenuBarExtra("MacHub", systemImage: "house.fill") {
            HubMenu().environmentObject(store)
        }
    }
}

// MARK: - Window

struct HubView: View {
    @EnvironmentObject private var store: HubStore
    // MACHUB_SELECT picks the open card for snapshots.
    @State private var selected: String? = ProcessInfo.processInfo.environment["MACHUB_SELECT"] ?? Catalog.apps.first?.id

    private let perRow = 4

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                ForEach(Array(stride(from: 0, to: Catalog.apps.count, by: perRow)), id: \.self) { start in
                    GridRow {
                        ForEach(start..<start + perRow, id: \.self) { index in
                            if index < Catalog.apps.count {
                                tile(Catalog.apps[index])
                            } else {
                                Color.clear.gridCellUnsizedAxes(.vertical)
                            }
                        }
                    }
                }
            }
            if let app = Catalog.apps.first(where: { $0.id == selected }) {
                DetailPanel(app: app)
                    .id(app.id)
                    .transition(.opacity.combined(with: .offset(y: -6)))
            }
            HubSettings()
            Text(L10n.t("Free & open source · no ads · no tracking", "Ücretsiz ve açık kaynak · reklam yok · takip yok"))
                .font(.system(size: 11, design: .rounded))
                .foregroundStyle(Theme.muted.opacity(0.8))
                .frame(maxWidth: .infinity)
        }
        .padding(22)
        .frame(width: 560)
        .fixedSize(horizontal: false, vertical: true)
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .fontDesign(.rounded)
    }

    private func tile(_ app: HubApp) -> some View {
        AppTile(app: app, selected: selected == app.id)
            .onTapGesture {
                withAnimation(.spring(duration: 0.35, bounce: 0.2)) {
                    selected = selected == app.id ? nil : app.id
                }
            }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(systemName: "house.fill")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(Theme.logo, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                .shadow(color: Color(hex: 0xF6B8C3).opacity(0.5), radius: 8, y: 3)
            VStack(alignment: .leading, spacing: 1) {
                Text("MacHub").font(.system(size: 20, weight: .bold, design: .rounded))
                Text(L10n.t("Your little apps, all cozy in one place", "Küçük uygulamaların, tek bir sıcak yuvada"))
                    .font(.system(size: 12.5, design: .rounded))
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
            let count = store.running.count
            HStack(spacing: 5) {
                Circle().fill(Pastel.mint.ink).frame(width: 6, height: 6)
                Text(L10n.t("\(count) running", "\(count) açık"))
            }
            .font(.system(size: 12, weight: .semibold, design: .rounded))
            .foregroundStyle(Theme.muted)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Theme.sunken, in: Capsule())
        }
    }
}

/// A small block in the grid: pastel icon, name, status and an on/off pill.
struct AppTile: View {
    @EnvironmentObject private var store: HubStore
    let app: HubApp
    let selected: Bool
    @State private var hovering = false

    var body: some View {
        let installed = store.isInstalled(app)
        let running = store.isRunning(app)

        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                AppBadge(app: app, size: 40)
                Spacer(minLength: 0)
                if installed {
                    Toggle("", isOn: Binding(get: { running }, set: { store.setRunning(app, $0) }))
                        .toggleStyle(PillToggleStyle(tint: app.pastel.ink, small: true))
                        .labelsHidden()
                        .help(running ? L10n.t("Quit", "Kapat") : L10n.t("Start", "Başlat"))
                }
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(app.name)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(!installed ? L10n.t("Not installed", "Kurulu değil")
                     : running ? L10n.t("Running", "Açık") : L10n.t("Off", "Kapalı"))
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(running ? app.pastel.ink : Theme.muted)
            }
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(
            fill: selected ? app.pastel.soft : Theme.surface,
            stroke: selected ? app.pastel.ink.opacity(0.45) : Theme.hairline,
            radius: 18
        )
        .scaleEffect(hovering && !selected ? 1.02 : 1)
        .animation(.spring(duration: 0.25), value: hovering)
        .onHover { hovering = $0 }
        .opacity(installed ? 1 : 0.55)
        .contentShape(Rectangle())
    }
}

/// The app's mark: its symbol in a soft pastel squircle.
struct AppBadge: View {
    let app: HubApp
    let size: CGFloat

    var body: some View {
        Image(systemName: app.symbol)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(app.pastel.ink)
            .frame(width: size, height: size)
            .background(app.pastel.soft, in: RoundedRectangle(cornerRadius: size * 0.32, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.32, style: .continuous)
                    .strokeBorder(app.pastel.ink.opacity(0.12))
            )
    }
}

/// Settings of the selected app, shown under the grid in the same window.
struct DetailPanel: View {
    @EnvironmentObject private var store: HubStore
    let app: HubApp

    var body: some View {
        let installed = store.isInstalled(app)
        let running = store.isRunning(app)

        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                AppBadge(app: app, size: 34)
                VStack(alignment: .leading, spacing: 1) {
                    Text(app.name).font(.system(size: 15, weight: .bold, design: .rounded))
                    Text(app.blurb)
                        .font(.system(size: 12, design: .rounded))
                        .foregroundStyle(Theme.muted)
                        .lineLimit(1)
                }
            }
            if installed {
                VStack(spacing: 0) {
                    ForEach(app.settings) { setting in
                        SettingRow(app: app, setting: setting)
                        Divider().overlay(Theme.hairline)
                    }
                    LoginRow(app: app, running: running)
                }
                .padding(.horizontal, 14)
                .background(Theme.sunken.opacity(0.55), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                if !store.speaksHub(app) {
                    Label(
                        L10n.t("This version applies changes on its next launch.", "Bu sürüm değişiklikleri bir sonraki açılışta uygular."),
                        systemImage: "info.circle"
                    )
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(Theme.muted)
                }
            } else {
                Label(L10n.t("Not in Applications yet.", "Henüz Uygulamalar klasöründe yok."), systemImage: "shippingbox")
                    .font(.system(size: 12.5, design: .rounded))
                    .foregroundStyle(Theme.muted)
            }
        }
        .padding(16)
        .card()
    }
}

struct SettingRow: View {
    @EnvironmentObject private var store: HubStore
    let app: HubApp
    let setting: HubSetting

    var body: some View {
        Group {
            switch setting.kind {
            case let .toggle(fallback):
                Toggle(isOn: Binding(
                    get: { store.bool(app, setting.key, default: fallback) },
                    set: { store.set(app, setting.key, $0) }
                )) {
                    Text(setting.title).frame(maxWidth: .infinity, alignment: .leading)
                }
                .toggleStyle(PillToggleStyle(tint: app.pastel.ink))

            case let .number(fallback, presets, unit, isInteger, range, step):
                NumberRow(
                    title: setting.title,
                    value: store.number(app, setting.key, default: fallback),
                    presets: presets,
                    unit: unit,
                    isInteger: isInteger,
                    range: range,
                    step: step,
                    tint: app.pastel,
                    set: { store.set(app, setting.key, isInteger ? Int($0) as Any : $0 as Any) }
                )
            }
        }
        .font(.system(size: 13, design: .rounded))
        .padding(.vertical, 10)
    }
}

/// Type a value, nudge it with − / +, or tap a preset chip. Always clamped to `range`.
struct NumberRow: View {
    let title: String
    let value: Double
    let presets: [Double]
    let unit: String
    let isInteger: Bool
    let range: ClosedRange<Double>
    let step: Double
    let tint: Pastel
    let set: (Double) -> Void

    @State private var draft = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .trailing, spacing: 8) {
            HStack {
                Text(title)
                Spacer()
                HStack(spacing: 2) {
                    nudge("minus", by: -step)
                    HStack(spacing: 3) {
                        TextField("", text: $draft)
                            .textFieldStyle(.plain)
                            .multilineTextAlignment(.center)
                            .font(.system(size: 13, weight: .semibold, design: .rounded).monospacedDigit())
                            .frame(width: 44)
                            .focused($focused)
                            .onSubmit(commit)
                        if !unit.isEmpty {
                            Text(unit)
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(Theme.muted)
                        }
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .background(Theme.surface, in: Capsule())
                    .overlay(Capsule().strokeBorder(focused ? tint.ink.opacity(0.6) : Theme.hairline, lineWidth: focused ? 1.5 : 1))
                    nudge("plus", by: step)
                }
                .padding(3)
                .background(tint.soft, in: Capsule())
                .help("\(Self.text(range.lowerBound))–\(Self.text(range.upperBound))\(unit.isEmpty ? "" : " " + unit)")
            }
            HStack(spacing: 6) {
                ForEach(presets, id: \.self) { preset in
                    let on = preset == value
                    Text(Self.text(preset))
                        .font(.system(size: 11, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(on ? Color.white : Theme.muted)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 3)
                        .background(on ? tint.ink : Theme.surface, in: Capsule())
                        .overlay(Capsule().strokeBorder(on ? Color.clear : Theme.hairline))
                        .contentShape(Capsule())
                        .onTapGesture { set(preset) }
                }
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

    private func nudge(_ symbol: String, by delta: Double) -> some View {
        Button {
            set(clamp(value + delta))
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(tint.ink)
                .frame(width: 22, height: 22)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
    }

    private func commit() {
        let cleaned = draft.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard let typed = Double(cleaned), typed.isFinite else {
            draft = Self.text(value)
            return
        }
        let clamped = clamp(isInteger ? typed.rounded() : typed)
        if clamped != value { set(clamped) }
        draft = Self.text(clamped)
    }

    private func clamp(_ number: Double) -> Double {
        min(max(number, range.lowerBound), range.upperBound)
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
        Toggle(isOn: Binding(
            get: { store.bool(app, HubProtocol.launchAtLoginKey, default: false) },
            set: { store.set(app, HubProtocol.launchAtLoginKey, $0) }
        )) {
            VStack(alignment: .leading, spacing: 1) {
                Text(L10n.t("Launch at login", "Girişte otomatik başlat"))
                if speaks && !running {
                    Text(L10n.t("Change it while the app is running", "Uygulama açıkken değiştirilebilir"))
                        .font(.system(size: 11, design: .rounded))
                        .foregroundStyle(Theme.muted)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .toggleStyle(PillToggleStyle(tint: app.pastel.ink))
        .font(.system(size: 13, design: .rounded))
        .padding(.vertical, 10)
        .disabled(!live)
        .opacity(live ? 1 : 0.6)
    }
}

/// MacHub's own little settings at the bottom of the window.
struct HubSettings: View {
    @EnvironmentObject private var store: HubStore

    var body: some View {
        VStack(spacing: 0) {
            Toggle(isOn: Binding(get: { store.showAppMenuBarIcons }, set: { store.showAppMenuBarIcons = $0 })) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(L10n.t("Show each app's own menu bar icon", "Her uygulamanın kendi menü çubuğu simgesi"))
                    Text(L10n.t("Off: MacHub's single icon handles them all", "Kapalıyken MacHub'ın tek simgesi hepsini yönetir"))
                        .font(.system(size: 11, design: .rounded))
                        .foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 10)
            Divider().overlay(Theme.hairline)
            Toggle(isOn: Binding(get: { store.launchesAtLogin }, set: { store.launchesAtLogin = $0 })) {
                Text(L10n.t("Launch MacHub at login", "MacHub'ı girişte başlat"))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 10)
        }
        .toggleStyle(PillToggleStyle(tint: Color(hex: 0xEE9AAB)))
        .font(.system(size: 13, design: .rounded))
        .padding(.horizontal, 16)
        .padding(.vertical, 2)
        .card()
    }
}
