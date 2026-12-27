//
//  RunEnvironment.swift
//  Strata
//

import Foundation

nonisolated enum RunEnvironment {
    /// "Strata", or "Strata Dev" in Debug builds, which have their own bundle id and so their own database.
    static var appName: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "Strata"
    }

    /// The unit tests are hosted inside the app, so its startup code runs for them too.
    static var isRunningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }
}
