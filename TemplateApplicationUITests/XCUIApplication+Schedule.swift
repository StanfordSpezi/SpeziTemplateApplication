//
// This source file is part of the Stanford Spezi Template Application open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import XCTest
import XCTestExtensions


extension XCUIApplication {
    /// Opens the Schedule tab and fills out today's Social Support Questionnaire.
    func completeQuestionnaire() throws {
        XCTAssertTrue(tabBars["Tab Bar"].buttons["Schedule"].waitForExistence(timeout: 5))
        tabBars["Tab Bar"].buttons["Schedule"].tap()

        XCTAssertTrue(buttons["Start Questionnaire"].waitForExistence(timeout: 2))
        buttons["Start Questionnaire"].tap()

        XCTAssertTrue(staticTexts["Social Support"].waitForExistence(timeout: 2))
        XCTAssertTrue(navigationBars.buttons["Cancel"].exists)

        XCTAssertTrue(staticTexts["None of the time"].exists)
        let noButton = staticTexts["None of the time"]

        let nextButton = buttons["Next"]

        for _ in 1...4 {
            XCTAssertFalse(nextButton.isEnabled)
            noButton.tap()
            XCTAssertTrue(nextButton.isEnabled)
            nextButton.tap()
            usleep(500_000)
        }

        XCTAssert(staticTexts["What is your age?"].waitForExistence(timeout: 0.5))
        XCTAssert(textFields["Tap to answer"].exists)
        try textFields["Tap to answer"].enter(value: "25")
        buttons["Done"].tap()

        XCTAssert(nextButton.isEnabled)
        nextButton.tap()

        XCTAssert(staticTexts["What is your preferred contact method?"].waitForExistence(timeout: 0.5))
        XCTAssert(staticTexts["E-mail"].exists)
        staticTexts["E-mail"].tap()

        XCTAssert(nextButton.isEnabled)
        nextButton.tap()

        // staticTexts["What is your e-mail?"] is not exposed in the accessibility hierarchy; it seems like a bug in ResearchKit.
        XCTAssert(textFields["Tap to answer"].exists)
        try textFields["Tap to answer"].enter(value: "leland@stanford.edu")

        XCTAssert(nextButton.isEnabled)
        nextButton.tap()

        XCTAssert(staticTexts["Thank you for taking the survey!"].waitForExistence(timeout: 0.5))
        XCTAssert(buttons["Done"].exists)
        buttons["Done"].tap()

        XCTAssert(staticTexts["Completed"].waitForExistence(timeout: 0.5))
    }
    
    /// Asserts that today's questionnaire is scheduled and hasn't been completed.
    func assertQuestionnaireNotCompleted() {
        XCTAssertTrue(tabBars["Tab Bar"].buttons["Schedule"].waitForExistence(timeout: 2))
        tabBars["Tab Bar"].buttons["Schedule"].tap()
        
        XCTAssertTrue(buttons["Start Questionnaire"].waitForExistence(timeout: 5))
        XCTAssertFalse(staticTexts["Completed"].exists)
    }
    
    /// Asserts that today's questionnaire is shown as completed.
    func assertQuestionnaireCompleted() {
        XCTAssertTrue(tabBars["Tab Bar"].buttons["Schedule"].waitForExistence(timeout: 2))
        tabBars["Tab Bar"].buttons["Schedule"].tap()
        
        XCTAssertTrue(staticTexts["Completed"].waitForExistence(timeout: 5))
        XCTAssertFalse(buttons["Start Questionnaire"].exists)
    }
}
