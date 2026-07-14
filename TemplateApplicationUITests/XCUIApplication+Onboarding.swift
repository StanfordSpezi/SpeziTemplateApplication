//
// This source file is part of the Stanford Spezi Template Application open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import XCTest
import XCTestExtensions
import XCTHealthKit
import XCTSpeziAccount
import XCTSpeziNotifications


extension XCUIApplication {
    func navigateOnboardingFlow(
        email: String = "leland@stanford.edu",
        repeated skippedIfRepeated: Bool = false
    ) throws {
        try navigateOnboardingFlowWelcome()
        try navigateOnboardingFlowInterestingModules()
        if staticTexts["Your Account"].waitForExistence(timeout: 2.0) {
            try navigateOnboardingAccount(email: email)
        }
        if staticTexts["Consent"].waitForExistence(timeout: 2.0) {
            try navigateOnboardingFlowConsent()
        }
        if !skippedIfRepeated {
            try navigateOnboardingFlowHealthKitAccess()
            try navigateOnboardingFlowNotification()
        }
    }

    func navigateOnboardingFlowWelcome() throws {
        XCTAssertTrue(staticTexts["Spezi\nTemplate Application"].waitForExistence(timeout: 5))

        XCTAssertTrue(buttons["Learn More"].exists)
        buttons["Learn More"].tap()
    }

    func navigateOnboardingFlowInterestingModules() throws {
        XCTAssertTrue(staticTexts["Interesting Modules"].waitForExistence(timeout: 5))

        for _ in 1..<4 {
            XCTAssertTrue(buttons["Next"].waitForExistence(timeout: 2))
            buttons["Next"].tap()
        }

        XCTAssertTrue(buttons["Next"].waitForExistence(timeout: 2))
        buttons["Next"].tap()
    }

    private func navigateOnboardingAccount(email: String) throws {
        if buttons["Logout"].exists {
            buttons["Logout"].tap()
        }

        XCTAssertTrue(buttons["Signup"].exists)
        buttons["Signup"].tap()


        XCTAssertTrue(staticTexts["Create a new Account"].waitForExistence(timeout: 2))

        try fillSignupForm(email: email, password: "StanfordRocks", name: PersonNameComponents(givenName: "Leland", familyName: "Stanford"))

        XCTAssertTrue(collectionViews.buttons["Signup"].waitForExistence(timeout: 2))
        collectionViews.buttons["Signup"].tap()

        if staticTexts["Consent"].waitForExistence(timeout: 4.0) && navigationBars.buttons["Back"].exists {
            navigationBars.buttons["Back"].tap()

            XCTAssertTrue(staticTexts["Leland Stanford"].waitForExistence(timeout: 2))
            XCTAssertTrue(staticTexts[email].exists)

            XCTAssertTrue(buttons["Next"].exists)
            buttons["Next"].tap()
        }
    }

    func navigateOnboardingFlowConsent() throws {
        XCTAssertTrue(staticTexts["Consent"].waitForExistence(timeout: 2))

        XCTAssertTrue(staticTexts["First Name"].exists)
        try textFields["Enter your first name…"].enter(value: "Leland")

        XCTAssertTrue(staticTexts["Last Name"].exists)
        try textFields["Enter your last name…"].enter(value: "Stanford")

        XCTAssertTrue(scrollViews["Signature Field"].exists)
        scrollViews["Signature Field"].swipeRight()

        XCTAssertTrue(buttons["I Consent"].exists)
        buttons["I Consent"].tap()
    }

    private func navigateOnboardingFlowHealthKitAccess() throws {
        XCTAssertTrue(staticTexts["HealthKit Access"].waitForExistence(timeout: 5))

        XCTAssertTrue(buttons["Grant Access"].exists)
        buttons["Grant Access"].tap()

        handleHealthKitAuthorization()
    }

    private func navigateOnboardingFlowNotification() throws {
        XCTAssertTrue(staticTexts["Notifications"].waitForExistence(timeout: 5))

        XCTAssertTrue(buttons["Allow Notifications"].exists)
        buttons["Allow Notifications"].tap()

        confirmNotificationAuthorization(action: .allow)
    }

    func assertOnboardingComplete() {
        let tabBar = tabBars["Tab Bar"]
        XCTAssertTrue(tabBar.buttons["Schedule"].waitForExistence(timeout: 2))
        XCTAssertTrue(tabBar.buttons["Contacts"].exists)
    }

    /// Asserts that the onboarding flow is shown from the start, instead of the app's content.
    func assertOnboardingShown() {
        XCTAssertTrue(staticTexts["Spezi\nTemplate Application"].waitForExistence(timeout: 10))
        XCTAssertFalse(tabBars["Tab Bar"].exists)
    }

    /// Logs out using the account overview.
    func logout() {
        XCTAssertTrue(navigationBars.buttons["Your Account"].waitForExistence(timeout: 2))
        navigationBars.buttons["Your Account"].tap()

        XCTAssertTrue(staticTexts["Account Overview"].waitForExistence(timeout: 5))
        XCTAssertTrue(buttons["Logout"].waitForExistence(timeout: 2))
        buttons["Logout"].tap()

        let logoutAlert = alerts["Are you sure you want to logout?"]
        XCTAssertTrue(logoutAlert.waitForExistence(timeout: 2))
        logoutAlert.buttons["Logout"].tap()
    }
}
