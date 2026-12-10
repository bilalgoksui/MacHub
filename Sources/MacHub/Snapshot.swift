import AppKit
import SwiftUI

/// `MACHUB_SNAPSHOT=/path/out.png MacHub` renders the hub offscreen to a PNG and quits.
/// Used to check the UI without showing a window or needing screen-recording access.
enum Snapshot {
    @MainActor
    static func runIfRequested(store: HubStore) {
        guard let path = ProcessInfo.processInfo.environment["MACHUB_SNAPSHOT"] else { return }
        let host = NSHostingView(rootView: HubView().environmentObject(store))
        if let look = ProcessInfo.processInfo.environment["MACHUB_APPEARANCE"] {
            host.appearance = NSAppearance(named: look == "dark" ? .darkAqua : .aqua)
        }
        let size = host.fittingSize
        let window = NSWindow(contentRect: NSRect(x: -5000, y: -5000, width: size.width, height: size.height),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            if let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) {
                host.cacheDisplay(in: host.bounds, to: rep)
                try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
            }
            exit(0)
        }
    }
}
