//
// This source file is part of the Stanford Spezi Template Application open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import XCTest
import XCTestExtensions
import XCTSpeziAccount


final class UserContextTests: XCTestCase {
    private static func uniqueEmail() -> String {
        "leland-\(UUID().uuidString.prefix(8).lowercased())@stanford.edu"
    }


    @MainActor
    override func setUp() async throws {
        continueAfterFailure = false
        XCUIApplication().resetAuthorizationStatus(for: .health)
    }


    @MainActor
    func testLogoutResetsUserContext() throws {
        let app = XCUIApplication()
        let email = Self.uniqueEmail()
        app.deleteAndLaunch(withSpringboardAppName: "Spezi")

        try app.navigateOnboardingFlow(email: email)
        app.assertOnboardingComplete()
        try app.completeQuestionnaire()

        app.logout()
        app.assertOnboardingShown()

        try app.navigateOnboardingFlowWelcome()
        try app.navigateOnboardingFlowInterestingModules()
        XCTAssertTrue(app.staticTexts["Your Account"].waitForExistence(timeout: 2))
        XCTAssertFalse(app.buttons["Logout"].exists)
        try app.login(email: email, password: "StanfordRocks")
        XCTAssertTrue(app.staticTexts["Consent"].waitForExistence(timeout: 5))
        try app.navigateOnboardingFlowConsent()
        app.assertOnboardingComplete()
        app.assertQuestionnaireNotCompleted()

        app.logout()
        app.assertOnboardingShown()
        app.terminate()
        app.launch()
        app.assertOnboardingShown()
    }

    @MainActor
    func testRelaunchKeepsUserContext() throws {
        let app = XCUIApplication()
        app.deleteAndLaunch(withSpringboardAppName: "Spezi")

        try app.navigateOnboardingFlow(email: Self.uniqueEmail())
        app.assertOnboardingComplete()
        try app.completeQuestionnaire()

        for _ in 1...2 {
            app.terminate()
            app.launch()

            app.assertOnboardingComplete()
            app.assertQuestionnaireCompleted()
        }

        // Firebase keeps the signed-in user in the keychain, which outlives the app; sign out so later tests start signed out.
        app.logout()
        app.assertOnboardingShown()
    }

    @MainActor
    func testLaunchWithoutAccountResetsUserContext() throws {
        let app = XCUIApplication()
        // Without Firebase, the app has a schedule and a completed onboarding but no account.
        app.launchArguments = ["--disableFirebase", "--skipOnboarding"]
        app.deleteAndLaunch(withSpringboardAppName: "Spezi")

        app.assertOnboardingComplete()
        try app.completeQuestionnaire()

        app.terminate()
        app.launchArguments = []
        app.launch()
        app.assertOnboardingShown()

        try app.navigateOnboardingFlow(email: Self.uniqueEmail())
        app.assertOnboardingComplete()
        app.assertQuestionnaireNotCompleted()
    }
}
