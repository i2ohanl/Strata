//
//  RunEnvironmentTests.swift
//  StrataTests
//

import Testing
@testable import Strata

struct RunEnvironmentTests {
    @Test func aTestRunIsRecognisedAsOne() {
        #expect(RunEnvironment.isRunningTests)
    }
}
