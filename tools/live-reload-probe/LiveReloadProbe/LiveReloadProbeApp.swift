import AppKit
import SharedUI
import SwiftUI

/// A throwaway app for scripts/live-reload-probe: it adopts LiveReload as an app would and reports, a few seconds
/// after each launch, what came back. Its window is off screen, invisible and ignores the mouse, and it has no Dock
/// icon, so a run never shows anything or takes focus. Launched with `-ProbeOut <folder>`.
@main struct LiveReloadProbeApp: App {
    init() {
        // Build 99 stands for a broken build: it quits as soon as it opens.
        if Self.version == "99" { exit(1) }
        LiveReload.start()
    }

    static let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
    static let out = UserDefaults.standard.string(forKey: "ProbeOut").map { URL(fileURLWithPath: $0) }

    var body: some Scene {
        WindowGroup(id: "probe") { ProbeView() }
    }
}

struct ProbeView: View {
    // In @AppStorage: it comes back after a reload. (@SceneStorage only does where the system restores windows.)
    @AppStorage("pick") private var pick = "a"
    @SceneStorage("scenePick") private var scenePick = "a"
    @State private var held = false
    @State private var window: NSWindow?

    var body: some View {
        Text("Live reload probe \(LiveReloadProbeApp.version): \(pick)")
            .frame(minWidth: 300, minHeight: 200)
            .background(HiddenWindow { window = $0 })
            .holdsLiveReload(held)
            .task {
                // The first build picks something, so a later one can show it came back.
                if LiveReloadProbeApp.version == "1" {
                    pick = "b"
                    scenePick = "b"
                }
                try? await Task.sleep(for: .seconds(3))
                report()
                while !Task.isCancelled {
                    if let out = LiveReloadProbeApp.out {
                        held = FileManager.default.fileExists(atPath: out.appendingPathComponent("hold").path)
                    }
                    try? await Task.sleep(for: .seconds(1))
                }
            }
    }

    /// Writes report-<build>.json: what this launch found.
    private func report() {
        guard let out = LiveReloadProbeApp.out else { return }
        let frame = window?.frame ?? .zero
        let front = NSWorkspace.shared.frontmostApplication
        // Front to back: where this app's window is against the frontmost app's first normal window.
        let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
        let pid = Int(getpid())
        let mine = list.firstIndex { ($0[kCGWindowOwnerPID as String] as? Int) == pid }
        let theirs = list.firstIndex {
            ($0[kCGWindowOwnerPID as String] as? Int) == Int(front?.processIdentifier ?? -1) && ($0[kCGWindowLayer as String] as? Int) == 0
        }
        let report: [String: Any] = [
            "build": LiveReloadProbeApp.version,
            "pid": pid,
            "pick": pick,
            "scenePick": scenePick,
            "frame": [frame.origin.x, frame.origin.y, frame.width, frame.height],
            "windows": NSApp.windows.filter(\.isVisible).count,
            "active": NSApp.isActive,
            "frontmost": front?.bundleIdentifier ?? "",
            "behindFrontmost": mine.map { m in theirs.map { m > $0 } ?? true } ?? true,
        ]
        let data = (try? JSONSerialization.data(withJSONObject: report, options: [.sortedKeys])) ?? Data()
        try? data.write(to: out.appendingPathComponent("report-\(LiveReloadProbeApp.version).json"))
    }
}

/// Hands over the window as soon as the view is in it, before it draws: invisible, unclickable and, on the first
/// build, far off screen.
struct HiddenWindow: NSViewRepresentable {
    let found: (NSWindow) -> Void

    func makeNSView(context _: Context) -> NSView { Probe(found: found) }
    func updateNSView(_: NSView, context _: Context) {}

    final class Probe: NSView {
        let found: (NSWindow) -> Void
        init(found: @escaping (NSWindow) -> Void) {
            self.found = found
            super.init(frame: .zero)
        }

        @available(*, unavailable) required init?(coder _: NSCoder) { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window else { return }
            window.alphaValue = 0
            window.ignoresMouseEvents = true
            if LiveReloadProbeApp.version == "1" {
                window.setFrame(NSRect(x: -20000, y: -20000, width: 512, height: 333), display: false)
            }
            found(window)
        }
    }
}
