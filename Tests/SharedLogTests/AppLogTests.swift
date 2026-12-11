import Foundation
import Testing
@testable import SharedLog

private enum SaveError: Error {
    case notFound
    case invalid(String)
}

private struct HTTPError: LogKind {
    let status: Int
    let body: String
    var logKind: String { "HTTP \(status)" }
}

private enum Described: Error, CustomStringConvertible {
    case first, missing
    var description: String { "missing note: buy milk" }
}

struct AppLogTests {
    @Test func anErrorsKindLeavesItsTextOut() {
        #expect(AppLog.kind(SaveError.notFound) == "SaveError.notFound")
        #expect(AppLog.kind(Described.missing) == "Described case 1")
        #expect(AppLog.kind(SaveError.invalid("my secret title")) == "SaveError.invalid")
        #expect(AppLog.kind(HTTPError(status: 503, body: "a note he wrote")) == "HTTP 503")
        #expect(AppLog.kind(URLError(.notConnectedToInternet)) == "URLError -1009")
        let decoding = DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "title: my secret title"))
        #expect(AppLog.kind(decoding) == "DecodingError.dataCorrupted")
        #expect(!AppLog.kind(NSError(domain: "x", code: 7, userInfo: [NSLocalizedDescriptionKey: "secret"])).contains("secret"))
    }

    @Test func aFailureSaysWhatIdAndKind() {
        #expect(LogChannel.failure("finishing workout", id: "w1", SaveError.notFound) == "finishing workout w1 failed: SaveError.notFound")
        #expect(LogChannel.failure("sync", id: nil, SaveError.invalid("x")) == "sync failed: SaveError.invalid")
        #expect(LogChannel.line("synced", id: nil) == "synced")
    }

    @Test func theCategoriesAreTheSameInEveryApp() {
        AppLog.sync.note("test")
        AppLog.store.failed("test", id: "1", SaveError.notFound)
        AppLog.network.note("test", id: "2")
        #expect(!AppLog.subsystem.isEmpty)
    }
}
