#if os(macOS)
    import AppKit
    import CoreGraphics
    import Observation
    import os
    import SwiftUI

    /// Live reload for a Mac app: a new build installed while the app runs loads by itself, and the app comes back
    /// where it was, without being quit by hand.
    ///
    /// The install step never replaces a running app. `scripts/install-mac-app` stages the new build beside it, as
    /// `.<Name>.app.staged`, under another name first so the app never sees half a bundle. The running app notices
    /// within a few seconds. Once nothing holds it, it quits normally and reopens on the new build. Its windows
    /// come back where they were (it keeps their frames), and so does anything the app keeps in `@AppStorage`:
    /// keep the selected screen and open item there. `@SceneStorage` comes back only where the system restores the
    /// windows, which it is asked to (`NSQuitAlwaysKeepsWindows`, for that quit only) but doesn't always do.
    /// A reload waits for any of these:
    /// - a `.holdsLiveReload(_:)` view that is mid-edit;
    /// - an edited document;
    /// - a sheet or modal;
    /// - the app being in front and touched in the last two minutes.
    ///
    /// As the app goes, the staged build is moved into its place, and a small shell watcher reopens it once this
    /// process has gone. It reopens in the background (`open -g`) if the app was in the background, so nothing comes
    /// in front of what he is doing.
    ///
    /// The copy it replaced is kept as `.<Name>.app.previous` until the new one has run for a few seconds. A new copy
    /// that doesn't get that far goes back to the previous one: the watcher puts it back if the new copy isn't
    /// running, or the next launch does if it finds the marker of a launch that never got healthy. Any move that
    /// fails leaves the old copy in place, so the app always opens.
    ///
    /// Adopting it is one line, first in the app's `init()`: `LiveReload.start()`. iPhone, iPad and Watch apps need
    /// nothing: installing a build there already replaces the app.
    @MainActor @Observable public final class LiveReload {
        public static let shared = LiveReload(app: Bundle.main.bundleURL)
        nonisolated static let log = Logger(subsystem: "SharedUI", category: "LiveReload")

        /// Whether a complete new build is staged beside this copy (for a "Restart to Update" item of the app's own).
        public private(set) var ready = false
        /// What holds a reload: each `.holdsLiveReload(true)` view adds its key while it has work to lose.
        private(set) var holds: Set<UUID> = []

        let app: URL
        private var timer: Timer?
        private var restartAfterQuit = false
        private var background = false

        /// How often it looks for a staged build.
        nonisolated static let checkEvery: TimeInterval = 5
        /// How long he must have left the keyboard and mouse alone while the app is in front.
        nonisolated static let quietFor: TimeInterval = 120
        /// How long a new copy runs before it counts as healthy and the previous copy goes.
        nonisolated static let healthyAfter: TimeInterval = 8
        /// Set in the app's own defaults for a reload's quit, so its windows come back; removed once the new copy is
        /// healthy, so an ordinary quit follows the system setting again.
        nonisolated static let keepWindowsKey = "NSQuitAlwaysKeepsWindows"
        nonisolated static let keptWindowsMarker = "SharedUI.liveReload.keptWindows"

        init(app: URL) {
            self.app = app
        }

        // MARK: Adopting

        /// Call first in the app's `init()`. A staged build left from before goes in at once and this process ends,
        /// and the new copy opens in its place. Otherwise it starts watching for one.
        public static func start() {
            if takeStagedAtLaunch() { exit(0) }
            shared.watch()
        }

        /// Quits and reopens on the staged build now, keeping the windows (for a "Restart to Update" menu item).
        public func restartNow() {
            check()
            guard ready else { return }
            keepWindows()
            keepFrames()
            restartAfterQuit = true
            NSApp.terminate(nil)
            // Still here: the app turned the quit down (or delays it). If it hasn't gone in 30 seconds, a later quit
            // by hand is an ordinary one again.
            Timer.scheduledTimer(withTimeInterval: 30, repeats: false) { _ in
                MainActor.assumeIsolated { LiveReload.shared.disarm() }
            }
        }

        private func disarm() {
            restartAfterQuit = false
            UserDefaults.standard.removeObject(forKey: Self.keepWindowsKey)
            UserDefaults.standard.removeObject(forKey: Self.keptWindowsMarker)
            UserDefaults.standard.removeObject(forKey: Self.framesKey)
        }

        func hold(_ key: UUID, _ on: Bool) {
            if on { holds.insert(key) } else { holds.remove(key) }
        }

        // MARK: Files beside the app

        nonisolated static func sibling(_ app: URL, _ suffix: String) -> URL {
            app.deletingLastPathComponent().appendingPathComponent(".\(app.lastPathComponent).\(suffix)")
        }

        /// Where `install-mac-app` stages a new build of this copy.
        nonisolated static func staged(for app: URL) -> URL { sibling(app, "staged") }
        /// The copy a swap replaced, kept until the new one is healthy.
        nonisolated static func previous(for app: URL) -> URL { sibling(app, "previous") }
        /// "staged" after a swap, "launched" once the new copy has started; gone once it is healthy.
        nonisolated static func probation(for app: URL) -> URL { sibling(app, "probation") }
        /// What the watcher did, one line each, for finding out why a reload didn't happen.
        nonisolated static func watchLog(for app: URL) -> URL { sibling(app, "watch.log") }

        /// A bundle counts only when it is whole: its Info.plist names an executable that is there.
        nonisolated static func isComplete(_ bundle: URL) -> Bool {
            let plist = NSDictionary(contentsOf: bundle.appendingPathComponent("Contents/Info.plist"))
            guard let name = plist?["CFBundleExecutable"] as? String else { return false }
            return FileManager.default.isExecutableFile(atPath: bundle.appendingPathComponent("Contents/MacOS/\(name)").path)
        }

        nonisolated static func bundleID(of bundle: URL) -> String? {
            NSDictionary(contentsOf: bundle.appendingPathComponent("Contents/Info.plist"))?["CFBundleIdentifier"] as? String
        }

        /// A staged build is taken only if it is whole and is the same app.
        nonisolated static func isStagedBuild(_ staged: URL, of app: URL) -> Bool {
            isComplete(staged) && bundleID(of: staged) != nil && bundleID(of: staged) == bundleID(of: app)
        }

        // MARK: Swapping

        /// Puts the staged build in this copy's place, keeping this copy as the previous one. Returns whether it did.
        /// After any failure the old copy is where it was.
        @discardableResult
        nonisolated static func swapIn(_ app: URL) -> Bool {
            let staged = staged(for: app)
            guard isStagedBuild(staged, of: app) else { return false }
            let fm = FileManager.default
            let previous = previous(for: app)
            try? fm.removeItem(at: previous)
            do {
                try fm.moveItem(at: app, to: previous)
            } catch {
                log.error("could not move the running copy aside: \(error.localizedDescription, privacy: .public)")
                return false
            }
            do {
                try fm.moveItem(at: staged, to: app)
            } catch {
                log.error("could not move the new build in: \(error.localizedDescription, privacy: .public)")
                try? fm.moveItem(at: previous, to: app)
                return false
            }
            try? "staged".write(to: probation(for: app), atomically: true, encoding: .utf8)
            return true
        }

        /// Puts the previous copy back after this one failed. Returns whether it did.
        nonisolated static func rollBack(_ app: URL) -> Bool {
            let fm = FileManager.default
            let previous = previous(for: app)
            guard isComplete(previous) else { return false }
            let bad = sibling(app, "bad")
            try? fm.removeItem(at: bad)
            do {
                try fm.moveItem(at: app, to: bad)
            } catch {
                return false
            }
            do {
                try fm.moveItem(at: previous, to: app)
            } catch {
                try? fm.moveItem(at: bad, to: app)
                return false
            }
            try? fm.removeItem(at: bad)
            try? fm.removeItem(at: probation(for: app))
            log.notice("the new build never got healthy: went back to the previous one")
            return true
        }

        /// At launch, before any window: a copy whose last launch never got healthy goes back to the previous one;
        /// a staged build replaces this copy. Returns whether this process should end now (another copy opens).
        nonisolated static func takeStagedAtLaunch(app: URL = Bundle.main.bundleURL) -> Bool {
            // Another copy of this same app is running: its bundle isn't moved from under it.
            guard !otherCopyRunning(app) else { return false }
            let probation = probation(for: app)
            let state = (try? String(contentsOf: probation, encoding: .utf8))?.trimmingCharacters(in: .whitespacesAndNewlines)
            if state == "launched", rollBack(app) {
                relaunch(app, background: false, watch: false)
                return true
            }
            if state == "staged" { try? "launched".write(to: probation, atomically: true, encoding: .utf8) }
            guard swapIn(app) else { return false }
            relaunch(app, background: false, watch: true)
            return true
        }

        nonisolated static func otherCopyRunning(_ app: URL) -> Bool {
            let me = getpid()
            let path = app.resolvingSymlinksInPath().path
            return NSWorkspace.shared.runningApplications.contains {
                $0.processIdentifier != me && $0.bundleURL?.resolvingSymlinksInPath().path == path
            }
        }

        // MARK: Watching

        private func watch() {
            guard timer == nil else { return }
            putFramesBack()
            check()
            timer = Timer.scheduledTimer(withTimeInterval: Self.checkEvery, repeats: true) { _ in
                MainActor.assumeIsolated { LiveReload.shared.tick() }
            }
            Timer.scheduledTimer(withTimeInterval: Self.healthyAfter, repeats: false) { _ in
                MainActor.assumeIsolated { LiveReload.shared.healthy() }
            }
            NotificationCenter.default.addObserver(
                forName: NSApplication.willTerminateNotification, object: nil, queue: nil
            ) { [app] _ in
                // Only now, as it quits: the running copy is never moved while it can still go on running. Quitting
                // by hand with a build staged takes it too, without reopening.
                let (restart, background) = MainActor.assumeIsolated {
                    LiveReload.shared.keepThisCopy()
                    return (LiveReload.shared.restartAfterQuit, LiveReload.shared.background)
                }
                let swapped = Self.swapIn(app)
                // A reload's quit always reopens: on the new build, or on this copy if the swap couldn't happen.
                if restart { Self.relaunch(app, background: background, watch: swapped) }
            }
        }

        func check() {
            let now = Self.isStagedBuild(Self.staged(for: app), of: app)
            if now != ready { ready = now }
        }

        private func tick() {
            check()
            guard ready else { return }
            let sheet = NSApp.modalWindow != nil || NSApp.windows.contains { $0.attachedSheet != nil }
            let edited = NSApp.windows.contains { $0.isDocumentEdited }
            let anyEvent = CGEventType(rawValue: ~0) ?? .null
            let idle = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyEvent)
            if Self.mayReload(ready: ready, held: !holds.isEmpty || edited, sheet: sheet, active: NSApp.isActive, idleSeconds: idle) {
                Self.log.notice("reloading onto the staged build (\(NSApp.isActive ? "in front" : "in the background", privacy: .public))")
                background = !NSApp.isActive
                restartNow()
            }
        }

        /// Whether to swap the staged build in now: one is ready, nothing holds it (unsaved work, a sheet), and he
        /// isn't using the app: it's in the background, or he hasn't touched the keyboard or mouse for `quietFor`.
        nonisolated static func mayReload(ready: Bool, held: Bool, sheet: Bool, active: Bool, idleSeconds: TimeInterval) -> Bool {
            ready && !held && !sheet && (!active || idleSeconds >= quietFor)
        }

        /// The quit that follows keeps the windows, so the next copy opens them where they were.
        private func keepWindows() {
            UserDefaults.standard.set(true, forKey: Self.keepWindowsKey)
            UserDefaults.standard.set(true, forKey: Self.keptWindowsMarker)
        }

        nonisolated static let framesKey = "SharedUI.liveReload.frames"

        /// Each open window's frame, by its identifier, for the next copy to put back.
        private func keepFrames() {
            var frames: [String: String] = [:]
            for window in NSApp.windows where window.isVisible {
                if let id = window.identifier?.rawValue { frames[id] = NSStringFromRect(window.frame) }
            }
            UserDefaults.standard.set(frames, forKey: Self.framesKey)
        }

        /// After a reload: puts each window back where it was as it opens, for its first few seconds (SwiftUI
        /// places a new window itself, and may do so after it first shows).
        private func putFramesBack() {
            guard let frames = UserDefaults.standard.dictionary(forKey: Self.framesKey) as? [String: String] else { return }
            UserDefaults.standard.removeObject(forKey: Self.framesKey)
            let until = Date().addingTimeInterval(3)
            Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { timer in
                MainActor.assumeIsolated {
                    for window in NSApp?.windows ?? [] {
                        guard let id = window.identifier?.rawValue, let kept = frames[id] else { continue }
                        let frame = NSRectFromString(kept)
                        if window.frame != frame { window.setFrame(frame, display: false) }
                    }
                }
                if Date() > until { timer.invalidate() }
            }
        }

        /// The previous copy goes: this one has run long enough, or quit normally.
        private func keepThisCopy() {
            let fm = FileManager.default
            guard fm.fileExists(atPath: Self.probation(for: app).path) else { return }
            try? fm.removeItem(at: Self.probation(for: app))
            try? fm.removeItem(at: Self.previous(for: app))
        }

        private func healthy() {
            keepThisCopy()
            // The windows are back: an ordinary quit follows the system setting again.
            if UserDefaults.standard.bool(forKey: Self.keptWindowsMarker), !restartAfterQuit {
                UserDefaults.standard.removeObject(forKey: Self.keepWindowsKey)
                UserDefaults.standard.removeObject(forKey: Self.keptWindowsMarker)
            }
        }

        /// Opens a fresh copy of the app at `app` once this process has gone, with the same launch arguments. With
        /// `watch`, it then waits for the new copy to get healthy (the previous copy goes); if the new copy isn't
        /// running and the previous one is still there, it puts the previous one back and opens that instead.
        nonisolated static func relaunch(_ app: URL, background: Bool, watch: Bool) {
            let executable = Bundle.main.executableURL?.lastPathComponent ?? app.deletingPathExtension().lastPathComponent
            var open = ["-n"]
            if background { open.append("-g") }
            if let fixed = ProcessInfo.processInfo.environment["CFFIXED_USER_HOME"] { open += ["--env", "CFFIXED_USER_HOME=\(fixed)"] }
            let script = """
            pid="$1"; app="$2"; prev="$3"; probation="$4"; log="$5"; exe="$6"; watch="$7"; shift 7
            trap '' HUP TERM INT PIPE
            say() { echo "$(date -u +%FT%TZ) $*" >> "$log"; }
            while kill -0 "$pid" 2>/dev/null; do sleep 0.2; done
            say "opening the new copy"
            /usr/bin/open "$@"
            [ "$watch" = 1 ] || exit 0
            i=0
            while [ $i -lt 45 ]; do
              [ -e "$prev" ] || { say "healthy"; exit 0; }
              sleep 1; i=$((i+1))
            done
            /bin/ps -axo comm= | /usr/bin/grep -qxF "$app/Contents/MacOS/$exe" && { say "running, left alone"; exit 0; }
            say "the new copy is not running: going back to the previous one"
            bad="$(dirname "$app")/.$(basename "$app").bad"
            rm -rf "$bad"
            mv "$app" "$bad" || exit 1
            mv "$prev" "$app" || { mv "$bad" "$app"; exit 1; }
            rm -rf "$bad" "$probation"
            /usr/bin/open "$@"
            """
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/bin/sh")
            p.arguments = ["-c", script, "sh", String(getpid()), app.path, previous(for: app).path, probation(for: app).path,
                           watchLog(for: app).path, executable, watch ? "1" : "0"]
                + open + [app.path, "--args"] + CommandLine.arguments.dropFirst()
            // Nothing tied to this process: the watcher outlives it.
            p.standardInput = FileHandle.nullDevice
            p.standardOutput = FileHandle.nullDevice
            p.standardError = FileHandle.nullDevice
            try? p.run()
        }
    }

    private struct LiveReloadHold: ViewModifier {
        let held: Bool
        @State private var key = UUID()

        func body(content: Content) -> some View {
            content
                .onAppear { LiveReload.shared.hold(key, held) }
                .onChange(of: held) { _, now in LiveReload.shared.hold(key, now) }
                .onDisappear { LiveReload.shared.hold(key, false) }
        }
    }

    public extension View {
        /// Holds a live reload while `held` is true: a draft, unsaved edits, a half-made choice he would lose.
        func holdsLiveReload(_ held: Bool) -> some View { modifier(LiveReloadHold(held: held)) }
    }
#endif
