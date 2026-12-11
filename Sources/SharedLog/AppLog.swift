import Foundation
import os

/// Where an app writes what went wrong, so `log show --predicate 'subsystem == "<bundle id>"'` can explain a failed sync,
/// save or request afterwards. Three categories, the same in every app: `sync` (sending and applying changes between
/// devices or a hub), `store` (the database and the files beside it) and `network` (requests that aren't sync).
///
/// Entries carry ids and error kinds only, never what someone typed or a server's text. `failed` and `note` take the
/// action as a `StaticString`, so it can't hold user content, and the error as its kind (`AppLog.kind`), never its
/// message:
///
/// ```swift
/// AppLog.store.failed("finishing workout", id: workout.id, error)  // "finishing workout <id> failed: ForgeError.invalid"
/// AppLog.sync.note("synced")
/// AppLog.sync.logger.info("pushed \(count, privacy: .public)")       // anything else: the Logger itself
/// ```
public enum AppLog {
    /// The app's bundle id; a command-line tool or test without one uses its process name.
    public static let subsystem = Bundle.main.bundleIdentifier ?? ProcessInfo.processInfo.processName

    /// Sending and applying changes between devices, or to and from a hub.
    public static let sync = LogChannel(category: "sync")
    /// Saving to and reading from the database and the files beside it.
    public static let store = LogChannel(category: "store")
    /// Requests to a server that aren't sync (a lookup, a download).
    public static let network = LogChannel(category: "network")

    /// An error's kind without its message, which can quote names, titles or notes. A `LogKind` error says its own
    /// kind; an enum error gives its type and case (`ForgeError.notFound`, never the case's values); `URLError` its
    /// code; other errors their type, domain and code.
    public static func kind(_ error: any Error) -> String {
        if let own = error as? any LogKind {
            return own.logKind
        }
        if let url = error as? URLError {
            return "URLError \(url.code.rawValue)"
        }
        let type = String(describing: Swift.type(of: error))
        let mirror = Mirror(reflecting: error)
        if mirror.displayStyle == .enum {
            // A case with values reflects as one child labelled with the case's name.
            if let name = mirror.children.first?.label {
                return "\(type).\(name)"
            }
            // One without values describes as its name, unless the type describes itself (that text could be anything):
            // then its number among the cases, which is what bridging to NSError gives.
            let describesItself = error is any CustomStringConvertible || error is any CustomDebugStringConvertible
                || error is any TextOutputStreamable || error is any LocalizedError
            return describesItself ? "\(type) case \((error as NSError).code)" : "\(type).\(String(describing: error))"
        }
        let ns = error as NSError
        return "\(type) \(ns.domain) \(ns.code)"
    }
}

/// An error that names its own kind for the log, when the type and case alone say too little (an HTTP status, say).
/// It must not include text someone typed or a server's message.
public protocol LogKind: Error {
    var logKind: String { get }
}

/// One category of an app's log.
public struct LogChannel: Sendable {
    /// The underlying `Logger`, for a message `failed` and `note` don't fit. Mark ids and counts `privacy: .public`
    /// and leave anything a person wrote out.
    public let logger: Logger

    public init(category: String) {
        logger = Logger(subsystem: AppLog.subsystem, category: category)
    }

    /// Logs an error: "<what> <id> failed: <kind>".
    public func failed(_ what: StaticString, id: String? = nil, _ error: any Error) {
        let line = Self.failure(what, id: id, error)
        logger.error("\(line, privacy: .public)")
    }

    /// Logs that something happened: "<what> <id>", at notice level so `log show` still has it later.
    public func note(_ what: StaticString, id: String? = nil) {
        let line = Self.line(what, id: id)
        logger.notice("\(line, privacy: .public)")
    }

    static func line(_ what: StaticString, id: String?) -> String {
        id.map { "\(what) \($0)" } ?? "\(what)"
    }

    static func failure(_ what: StaticString, id: String?, _ error: any Error) -> String {
        "\(line(what, id: id)) failed: \(AppLog.kind(error))"
    }
}
