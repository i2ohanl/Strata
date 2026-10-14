//
//  RunEnvironmentTests.swift
//  StrataTests
//

import Testing
@testable import Strata

struct RunEnvironmentTests {
    /// If this fails, app startup would raise a permission prompt and queue
    /// real notifications during every test run.
    @Test func aTestRunIsRecognisedAsOne() {
        #expect(RunEnvironment.isRunningTests)
    }
}
