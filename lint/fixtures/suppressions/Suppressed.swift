// Two suppressions for the suppression check's fixtures: scripts/check runs it with each .allow file here.
import Foundation

// swiftlint:disable:next force_try
let pattern = try! NSRegularExpression(pattern: "[a-z]+")

// swiftformat:disable redundantSelf
struct Thing { var name = "" }
