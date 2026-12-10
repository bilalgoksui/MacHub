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

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header
                ForEach(Catalog.apps) { app in
                    AppCard(app: app)
                }
                Text(L10n.t("Free & open source · no ads · no tracking", "Ücretsiz ve açık kaynak · reklam yok · takip yok"))
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 4)
            }
            .padding(20)
        }
        .frame(width: 520)
        .frame(minHeight: 560, idealHeight: 720)
        .background(.background)
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(systemName: "square.grid.2x2.fill")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(
                    LinearGradient(colors: [.pink, .orange], startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                )
            VStack(alignment: .leading, spacing: 2) {
                Text("MacHub").font(.title2.bold())
                Text(L10n.t("Your little apps, in one place", "Küçük uygulamaların, tek yerde"))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            let count = store.running.count
            Text(L10n.t("\(count) running", "\(count) çalışıyor"))
                .font(.callout.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .padding(.bottom, 4)
    }
}

struct AppCard: View {
    @EnvironmentObject private var store: HubStore
    let app: HubApp

    var body: some View {
        let installed = store.isInstalled(app)
        let running = store.isRunning(app)

        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                AppIcon(app: app, icon: store.icon(app))
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(app.name).font(.headline)
                        StatusPill(installed: installed, running: running)
                    }
                    Text(app.blurb)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                if installed {
                    Toggle("", isOn: Binding(get: { running }, set: { store.setRunning(app, $0) }))
                        .toggleStyle(.switch)
                        .labelsHidden()
                        .help(running ? L10n.t("Quit", "Kapat") : L10n.t("Start", "Başlat"))
                }
            }

            if installed {
                Divider()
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
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(app.tint.opacity(0.07))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(app.tint.opacity(0.18))
        )
        .opacity(installed ? 1 : 0.6)
    }
}

struct AppIcon: View {
    let app: HubApp
    let icon: NSImage?

    var body: some View {
        Group {
            if let icon {
                Image(nsImage: icon)
                    .resizable()
            } else {
                Image(systemName: app.symbol)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(app.tint.gradient, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
        .frame(width: 40, height: 40)
    }
}

struct StatusPill: View {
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
        .font(.caption.weight(.medium))
        .foregroundStyle(color)
        .padding(.horizontal, 7)
        .padding(.vertical, 2)
        .background(color.opacity(0.12), in: Capsule())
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

        case let .number(fallback, options, unit, isInteger, custom):
            NumberRow(
                title: setting.title,
                value: store.number(app, setting.key, default: fallback),
                options: options,
                unit: unit,
                custom: custom,
                set: { store.set(app, setting.key, isInteger ? Int($0) as Any : $0 as Any) }
            )
        }
    }
}

struct NumberRow: View {
    let title: String
    let value: Double
    let options: [Double]
    let unit: String
    let custom: ClosedRange<Double>?
    let set: (Double) -> Void

    private static let customTag = -1.0

    var body: some View {
        let isCustom = !options.contains(value)
        HStack {
            Text(title)
            Spacer()
            if let custom, isCustom {
                Stepper(value: Binding(get: { value }, set: { set($0) }), in: custom, step: 10) {
                    Text(label(value)).monospacedDigit()
                }
            }
            Picker("", selection: Binding(
                get: { isCustom ? Self.customTag : value },
                set: { picked in
                    if picked == Self.customTag {
                        // Start the custom value somewhere new so the stepper shows up.
                        set(min(custom?.upperBound ?? value, value + 10))
                    } else {
                        set(picked)
                    }
                }
            )) {
                ForEach(options, id: \.self) { Text(label($0)).tag($0) }
                if custom != nil {
                    Text(L10n.t("Custom…", "Özel…")).tag(Self.customTag)
                }
            }
            .labelsHidden()
            .fixedSize()
        }
    }

    private func label(_ number: Double) -> String {
        let text = String(Int(number))
        return unit.isEmpty ? text : "\(text) \(unit)"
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
