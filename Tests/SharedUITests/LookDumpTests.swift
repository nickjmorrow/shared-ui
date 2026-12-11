import Foundation
import Testing
@testable import SharedUI

/// Writes the themes and plates as a look file holds them, so the look files can be checked against the Swift that
/// first held these values (and, in `scripts/reskin --prove`, against what a look file regenerates).
@Test func dumpTheLook() throws {
    guard let out = ProcessInfo.processInfo.environment["SHARED_UI_DUMP_LOOK"] else { return }
    let look = SharedLook.dumpSource()
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
    try encoder.encode(look).write(to: URL(fileURLWithPath: out))
}
