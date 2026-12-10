import SwiftUI

@main
struct MacHubApp: App {
    @StateObject private var store = HubStore()

    init() {
        if ProcessInfo.processInfo.environment["MACHUB_SNAPSHOT"] != nil {
            NSApplication.shared.setActivationPolicy(.prohibited)
            DispatchQueue.main.async { Snapshot.runIfRequested(store: HubStore()) }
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
    }
}

struct HubView: View {
    @EnvironmentObject private var store: HubStore
    @State private var selected: String? = Catalog.apps.first?.id

    private let perRow = 4

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            Grid(horizontalSpacing: 10, verticalSpacing: 10) {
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
                    .transition(.opacity.combined(with: .scale(scale: 0.97, anchor: .top)))
            }
            Text(L10n.t("Free & open source · no ads · no tracking", "Ücretsiz ve açık kaynak · reklam yok · takip yok"))
                .font(.footnote)
                .foregroundStyle(.tertiary)
                .frame(maxWidth: .infinity)
        }
        .padding(18)
        .frame(width: 540)
        .fixedSize(horizontal: false, vertical: true)
        .background(.background)
    }

    private func tile(_ app: HubApp) -> some View {
        AppTile(app: app, selected: selected == app.id)
            .onTapGesture {
                withAnimation(.spring(duration: 0.3)) {
                    selected = selected == app.id ? nil : app.id
                }
            }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "square.grid.2x2.fill")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(
                    LinearGradient(colors: [.pink, .orange], startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                )
            VStack(alignment: .leading, spacing: 1) {
                Text("MacHub").font(.title3.bold())
                Text(L10n.t("Your little apps, in one place", "Küçük uygulamaların, tek yerde"))
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            let count = store.running.count
            Text(L10n.t("\(count) running", "\(count) çalışıyor"))
                .font(.callout.weight(.medium))
                .foregroundStyle(.secondary)
        }
    }
}

/// A small block in the grid: icon, name, status and an on/off switch.
struct AppTile: View {
    @EnvironmentObject private var store: HubStore
    let app: HubApp
    let selected: Bool

    var body: some View {
        let installed = store.isInstalled(app)
        let running = store.isRunning(app)

        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                AppIcon(app: app, icon: store.icon(app), size: 38)
                Spacer(minLength: 0)
                if installed {
                    Toggle("", isOn: Binding(get: { running }, set: { store.setRunning(app, $0) }))
                        .toggleStyle(.switch)
                        .controlSize(.mini)
                        .labelsHidden()
                        .help(running ? L10n.t("Quit", "Kapat") : L10n.t("Start", "Başlat"))
                }
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(app.name)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                StatusDot(installed: installed, running: running)
            }
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(app.tint.opacity(selected ? 0.2 : 0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(app.tint.opacity(selected ? 0.7 : 0.18), lineWidth: selected ? 1.5 : 1)
        )
        .opacity(installed ? 1 : 0.55)
        .contentShape(Rectangle())
    }
}

/// Settings of the selected app, shown under the grid in the same window.
struct DetailPanel: View {
    @EnvironmentObject private var store: HubStore
    let app: HubApp

    var body: some View {
        let installed = store.isInstalled(app)
        let running = store.isRunning(app)

        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                AppIcon(app: app, icon: store.icon(app), size: 28)
                VStack(alignment: .leading, spacing: 1) {
                    Text(app.name).font(.headline)
                    Text(app.blurb).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            Divider()
            if installed {
                VStack(spacing: 8) {
                    ForEach(app.settings) { setting in
                        SettingRow(app: app, setting: setting)
                    }
                    LoginRow(app: app, running: running)
                }
                if !store.speaksHub(app) {
                    Label(
                        L10n.t("This version applies changes on its next launch.", "Bu sürüm değişiklikleri bir sonraki açılışta uygular."),
                        systemImage: "info.circle"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            } else {
                Label(L10n.t("Not installed in Applications yet.", "Henüz Uygulamalar klasöründe kurulu değil."), systemImage: "shippingbox")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(app.tint.opacity(0.07))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(app.tint.opacity(0.25))
        )
    }
}

struct AppIcon: View {
    let app: HubApp
    let icon: NSImage?
    let size: CGFloat

    var body: some View {
        Group {
            if let icon {
                Image(nsImage: icon)
                    .resizable()
            } else {
                Image(systemName: app.symbol)
                    .font(.system(size: size * 0.45, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(app.tint.gradient, in: RoundedRectangle(cornerRadius: size * 0.25, style: .continuous))
            }
        }
        .frame(width: size, height: size)
    }
}

struct StatusDot: View {
    let installed: Bool
    let running: Bool

    var body: some View {
        let (text, color): (String, Color) = !installed
            ? (L10n.t("Not installed", "Kurulu değil"), .gray)
            : running ? (L10n.t("Running", "Çalışıyor"), .green) : (L10n.t("Off", "Kapalı"), .secondary)
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(text)
        }
        .font(.caption)
        .foregroundStyle(color)
    }
}

struct SettingRow: View {
    @EnvironmentObject private var store: HubStore
    let app: HubApp
    let setting: HubSetting

    var body: some View {
        switch setting.kind {
        case let .toggle(fallback):
            Toggle(isOn: Binding(
                get: { store.bool(app, setting.key, default: fallback) },
                set: { store.set(app, setting.key, $0) }
            )) {
                Text(setting.title).frame(maxWidth: .infinity, alignment: .leading)
            }
            .toggleStyle(.switch)
            .controlSize(.small)

        case let .number(fallback, presets, unit, isInteger, range, step):
            NumberRow(
                title: setting.title,
                value: store.number(app, setting.key, default: fallback),
                presets: presets,
                unit: unit,
                isInteger: isInteger,
                range: range,
                step: step,
                set: { store.set(app, setting.key, isInteger ? Int($0) as Any : $0 as Any) }
            )
        }
    }
}

/// Type a value, nudge it with the stepper, or pick a preset. Always clamped to `range`.
struct NumberRow: View {
    let title: String
    let value: Double
    let presets: [Double]
    let unit: String
    let isInteger: Bool
    let range: ClosedRange<Double>
    let step: Double
    let set: (Double) -> Void

    @State private var draft = ""
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 6) {
            Text(title)
            Spacer()
            TextField("", text: $draft)
                .textFieldStyle(.roundedBorder)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .frame(width: 62)
                .focused($focused)
                .onSubmit(commit)
                .help("\(Self.text(range.lowerBound))–\(Self.text(range.upperBound))")
            if !unit.isEmpty {
                Text(unit).foregroundStyle(.secondary)
            }
            Stepper("", value: Binding(get: { value }, set: { set(clamp($0)) }), in: range, step: step)
                .labelsHidden()
            Menu {
                ForEach(presets, id: \.self) { preset in
                    Button(unit.isEmpty ? Self.text(preset) : "\(Self.text(preset)) \(unit)") { set(preset) }
                }
            } label: {
                Image(systemName: "chevron.down.circle")
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help(L10n.t("Presets", "Hazır değerler"))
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
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .toggleStyle(.switch)
        .controlSize(.small)
        .disabled(!live)
    }
}
