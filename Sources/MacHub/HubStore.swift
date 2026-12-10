import AppKit

@MainActor
final class HubStore: ObservableObject {
    @Published private(set) var running: Set<String> = []
    @Published private(set) var tick = 0

    private var observers: [NSObjectProtocol] = []

    init() {
        refreshRunning()
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.refreshRunning() }
            })
        }
    }

    func refreshRunning() {
        for app in Catalog.apps {
            CFPreferencesAppSynchronize(app.bundleID as CFString)
        }
        let ids = Set(NSWorkspace.shared.runningApplications.compactMap(\.bundleIdentifier))
        running = Set(Catalog.apps.map(\.bundleID).filter(ids.contains))
        tick += 1
    }

    // MARK: Status

    func isInstalled(_ app: HubApp) -> Bool {
        FileManager.default.fileExists(atPath: app.path)
    }

    /// The app's own icon, when its bundle ships one.
    func icon(_ app: HubApp) -> NSImage? {
        let info = Bundle(path: app.path)?.infoDictionary ?? [:]
        guard info["CFBundleIconFile"] != nil || info["CFBundleIconName"] != nil else { return nil }
        return NSWorkspace.shared.icon(forFile: app.path)
    }

    func isRunning(_ app: HubApp) -> Bool {
        running.contains(app.bundleID)
    }

    /// True when the installed app listens to the hub (applies changes live).
    func speaksHub(_ app: HubApp) -> Bool {
        _ = tick
        return defaults(app).integer(forKey: HubProtocol.versionKey) >= 1
    }

    // MARK: Start / stop

    func setRunning(_ app: HubApp, _ on: Bool) {
        if on {
            let config = NSWorkspace.OpenConfiguration()
            config.activates = false
            NSWorkspace.shared.openApplication(at: URL(fileURLWithPath: app.path), configuration: config) { _, _ in
                Task { @MainActor in self.refreshRunning() }
            }
        } else {
            NSRunningApplication.runningApplications(withBundleIdentifier: app.bundleID).forEach { $0.terminate() }
        }
    }

    // MARK: Settings

    func defaults(_ app: HubApp) -> UserDefaults {
        UserDefaults(suiteName: app.bundleID) ?? .standard
    }

    func bool(_ app: HubApp, _ key: String, default fallback: Bool) -> Bool {
        _ = tick
        return defaults(app).object(forKey: key) as? Bool ?? fallback
    }

    func number(_ app: HubApp, _ key: String, default fallback: Double) -> Double {
        _ = tick
        return (defaults(app).object(forKey: key) as? NSNumber)?.doubleValue ?? fallback
    }

    func set(_ app: HubApp, _ key: String, _ value: Any) {
        defaults(app).set(value, forKey: key)
        CFPreferencesAppSynchronize(app.bundleID as CFString)
        tick += 1
        DistributedNotificationCenter.default().postNotificationName(
            HubProtocol.settingsChanged, object: app.bundleID, userInfo: nil, deliverImmediately: true
        )
    }
}
