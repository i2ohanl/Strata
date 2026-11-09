//
//  RunEnvironment.swift
//  Strata
//

import Foundation

nonisolated enum RunEnvironment {
    /// The unit tests are hosted inside the app, so its startup code runs for them too.
    static var isRunningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }
}
