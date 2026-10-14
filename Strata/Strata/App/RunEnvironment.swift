//
//  RunEnvironment.swift
//  Strata
//

import Foundation

nonisolated enum RunEnvironment {
    /// Whether this process is the host of a test run. The unit tests are
    /// hosted inside the app, so its startup code runs for them too; anything
    /// that reaches outside the process — a system permission prompt, a
    /// notification — checks this first.
    static var isRunningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }
}
