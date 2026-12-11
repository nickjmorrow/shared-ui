#if os(macOS)
    import Foundation
    import Testing
    @testable import SharedUI

    /// LiveReload's file moves on made-up bundles in a temporary folder, its rule for when to reload, and
    /// scripts/install-mac-app. The full restart is checked by tools/live-reload-probe, off screen.
    @MainActor struct LiveReloadTests {
        let dir: URL

        init() throws {
            dir = FileManager.default.temporaryDirectory.appendingPathComponent("live-reload-\(UUID().uuidString)")
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }

        /// A bundle with an Info.plist and an executable that prints `mark`.
        @discardableResult
        func bundle(_ name: String, id: String = "dev.sharedui.example", mark: String, executable: Bool = true) throws -> URL {
            let app = dir.appendingPathComponent(name)
            let macos = app.appendingPathComponent("Contents/MacOS")
            try FileManager.default.createDirectory(at: macos, withIntermediateDirectories: true)
            let plist: NSDictionary = ["CFBundleExecutable": "Example", "CFBundleIdentifier": id]
            try plist.write(to: app.appendingPathComponent("Contents/Info.plist"))
            let exe = macos.appendingPathComponent("Example")
            try "#!/bin/sh\necho \(mark)\n".write(to: exe, atomically: true, encoding: .utf8)
            if executable { try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: exe.path) }
            return app
        }

        func mark(_ app: URL) -> String? {
            try? String(contentsOf: app.appendingPathComponent("Contents/MacOS/Example"), encoding: .utf8)
                .split(separator: "\n").last.map(String.init)
        }

        func exists(_ url: URL) -> Bool { FileManager.default.fileExists(atPath: url.path) }

        @Test func aStagedBuildGoesInAndTheOldOneIsKept() throws {
            let app = try bundle("Example.app", mark: "old")
            try bundle(".Example.app.staged", mark: "new")
            #expect(LiveReload.swapIn(app))
            #expect(mark(app) == "echo new")
            #expect(mark(LiveReload.previous(for: app)) == "echo old")
            #expect(!exists(LiveReload.staged(for: app)))
            #expect((try? String(contentsOf: LiveReload.probation(for: app), encoding: .utf8)) == "staged")
        }

        @Test func onlyAWholeBuildOfTheSameAppIsTaken() throws {
            let app = try bundle("Example.app", mark: "old")
            #expect(!LiveReload.swapIn(app), "nothing staged")
            try bundle(".Example.app.staged", id: "dev.sharedui.other", mark: "other")
            #expect(!LiveReload.swapIn(app), "another app's build")
            try FileManager.default.removeItem(at: LiveReload.staged(for: app))
            try bundle(".Example.app.staged", mark: "half", executable: false)
            #expect(!LiveReload.swapIn(app), "no executable yet")
            #expect(mark(app) == "echo old" && !exists(LiveReload.previous(for: app)))
        }

        @Test func aBuildThatNeverGotHealthyGoesBack() throws {
            let app = try bundle("Example.app", mark: "old")
            try bundle(".Example.app.staged", mark: "new")
            #expect(LiveReload.swapIn(app))
            #expect(LiveReload.rollBack(app))
            #expect(mark(app) == "echo old")
            #expect(!exists(LiveReload.previous(for: app)) && !exists(LiveReload.probation(for: app)))
            #expect(!LiveReload.rollBack(app), "nothing left to go back to")
            #expect(mark(app) == "echo old")
        }

        @Test func itReloadsOnlyWhenHeIsNotUsingTheApp() {
            let quiet = LiveReload.quietFor
            #expect(LiveReload.mayReload(ready: true, held: false, sheet: false, active: false, idleSeconds: 0))
            #expect(LiveReload.mayReload(ready: true, held: false, sheet: false, active: true, idleSeconds: quiet))
            #expect(!LiveReload.mayReload(ready: true, held: false, sheet: false, active: true, idleSeconds: quiet - 1))
            #expect(!LiveReload.mayReload(ready: false, held: false, sheet: false, active: false, idleSeconds: 999))
            #expect(!LiveReload.mayReload(ready: true, held: true, sheet: false, active: false, idleSeconds: 999))
            #expect(!LiveReload.mayReload(ready: true, held: false, sheet: true, active: false, idleSeconds: 999))
        }

        @Test func aHoldStopsAReload() {
            let reload = LiveReload(app: dir.appendingPathComponent("Example.app"))
            let key = UUID()
            reload.hold(key, true)
            #expect(reload.holds == [key])
            reload.hold(key, false)
            #expect(reload.holds.isEmpty)
        }

        /// Runs scripts/install-mac-app; returns its output.
        func install(_ built: URL, _ dest: URL, stage: Bool = false, status: Int32 = 0) throws -> String {
            let script = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
                .deletingLastPathComponent().appendingPathComponent("scripts/install-mac-app")
            let p = Process()
            p.executableURL = script
            p.arguments = [built.path, dest.path]
            if stage { p.environment = ["LIVE_RELOAD_STAGE": "1", "PATH": "/usr/bin:/bin"] }
            let out = Pipe()
            p.standardOutput = out
            try p.run()
            p.waitUntilExit()
            #expect(p.terminationStatus == status)
            return String(decoding: out.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        }

        /// Starts the installed copy for real: its executable becomes a copy of /bin/sleep, run from inside the bundle,
        /// so `ps` shows a process at <dest>/Contents/MacOS. No window, no Dock icon.
        func run(_ dest: URL) throws -> Process {
            let exe = dest.appendingPathComponent("Contents/MacOS/Example")
            try FileManager.default.removeItem(at: exe)
            try FileManager.default.copyItem(atPath: "/bin/sleep", toPath: exe.path)
            let p = Process()
            p.executableURL = exe
            p.arguments = ["30"]
            try p.run()
            return p
        }

        func snapshot(_ app: URL) throws -> [String: Date] {
            var out: [String: Date] = [:]
            for case let file as URL in FileManager.default.enumerator(at: app, includingPropertiesForKeys: [.contentModificationDateKey])! {
                out[file.path] = try file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
            }
            return out
        }

        @Test func aRunningCopyIsNeverWrittenAndTheBuildIsStaged() throws {
            let dest = dir.appendingPathComponent("Apps/Example.app")
            _ = try install(try bundle("Built.app", mark: "one"), dest)
            let copy = try run(dest)
            defer { copy.terminate() }
            let before = try snapshot(dest)
            let out = try install(try bundle("Next.app", mark: "two"), dest)
            #expect(out.hasPrefix("staged:"), "\(out)")
            #expect(copy.isRunning, "the running copy is never quit")
            #expect(try snapshot(dest) == before, "not one file of the running bundle is written")
            #expect(mark(LiveReload.staged(for: dest)) == "echo two")
            #expect(out.contains("doesn't have LiveReload"), "a copy without LiveReload is named")
            let parts = try FileManager.default.contentsOfDirectory(atPath: dest.deletingLastPathComponent().path)
            #expect(parts.filter { $0.contains(".part") }.isEmpty)
        }

        /// The copy runs by another spelling of its path: through a symlinked folder, and named in other letter case.
        @Test func aCopyOpenedByAnotherPathIsStillSeen() throws {
            let dest = dir.appendingPathComponent("Apps/Example.app")
            _ = try install(try bundle("Built.app", mark: "one"), dest)
            let link = dir.appendingPathComponent("Link")
            try FileManager.default.createSymbolicLink(at: link, withDestinationURL: dir.appendingPathComponent("Apps"))
            let exe = dest.appendingPathComponent("Contents/MacOS/Example")
            try FileManager.default.removeItem(at: exe)
            try FileManager.default.copyItem(atPath: "/bin/sleep", toPath: exe.path)
            let copy = Process()
            copy.executableURL = link.appendingPathComponent("Example.app/Contents/MacOS/Example")
            copy.arguments = ["30"]
            try copy.run()
            defer { copy.terminate() }
            let before = try snapshot(dest)
            let otherCase = dir.appendingPathComponent("apps/example.app")
            let out = try install(try bundle("Next.app", mark: "two"), otherCase)
            #expect(out.hasPrefix("staged:"), "\(out)")
            #expect(copy.isRunning)
            #expect(try snapshot(dest) == before)
        }

        @Test func aStagingThatFailsLeavesTheInstalledAppAlone() throws {
            let dest = dir.appendingPathComponent("Apps/Example.app")
            _ = try install(try bundle("Built.app", mark: "one"), dest)
            let copy = try run(dest)
            defer { copy.terminate() }
            let before = try snapshot(dest)
            let folder = dest.deletingLastPathComponent()
            try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: folder.path)
            defer { try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folder.path) }
            _ = try install(try bundle("Next.app", mark: "two"), dest, status: 1)
            #expect(copy.isRunning)
            #expect(try snapshot(dest) == before)
            #expect(!exists(LiveReload.staged(for: dest)))
        }

        @Test func anotherAppIsNeverReplaced() throws {
            let dest = dir.appendingPathComponent("Apps/Example.app")
            _ = try install(try bundle("Built.app", mark: "one"), dest)
            let other = try bundle("Other.app", id: "dev.sharedui.other", mark: "other")
            let out = try install(other, dest, status: 1)
            #expect(out.contains("another app"))
            #expect(mark(dest) == "echo one")
        }

        @Test func theInstallScriptInstallsOrStages() throws {
            let built = try bundle("Built.app", mark: "one")
            let dest = dir.appendingPathComponent("Apps/Example.app")
            #expect(try install(built, dest).hasPrefix("installed:"))
            #expect(mark(dest) == "echo one")
            let next = try bundle("Next.app", mark: "two")
            #expect(try install(next, dest, stage: true).hasPrefix("staged:"))
            #expect(mark(dest) == "echo one", "the installed copy is left alone")
            #expect(mark(LiveReload.staged(for: dest)) == "echo two")
            #expect(!exists(dest.deletingLastPathComponent().appendingPathComponent(".Example.app.staged.part")))
            // With nothing running, the next install goes straight in and the stale staged build goes.
            #expect(try install(next, dest).hasPrefix("installed:"))
            #expect(mark(dest) == "echo two" && !exists(LiveReload.staged(for: dest)))
        }
    }
#endif
