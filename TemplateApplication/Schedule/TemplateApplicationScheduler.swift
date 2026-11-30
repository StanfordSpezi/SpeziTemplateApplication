//
// This source file is part of the Stanford Spezi Template Application open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Foundation
import class ModelsR4.Questionnaire
import class ModelsR4.QuestionnaireResponse
import Spezi
import SpeziScheduler
import SpeziViews


@MainActor
@Observable
final class TemplateApplicationScheduler: Module, DefaultInitializable, EnvironmentAccessible {
    @Dependency(Scheduler.self) @ObservationIgnored private var scheduler
    
    var viewState: ViewState = .idle
    
    
    nonisolated init() {}
    
    
    func configure() {
        // With an account, `TemplateApplicationStandard` creates the tasks on sign-in and removes them on sign-out.
        if !FeatureFlags.accountRequired {
            createOrUpdateTasks()
        }
    }
    
    func createOrUpdateTasks() {
        do {
            try scheduler.createOrUpdateTask(
                id: "social-support-questionnaire",
                title: "Social Support Questionnaire",
                instructions: "Please fill out the Social Support Questionnaire every day.",
                category: .questionnaire,
                schedule: .daily(hour: 8, minute: 0, startingAt: .today)
            ) { context in
                context.questionnaire = Bundle.main.questionnaire(withName: "SocialSupportQuestionnaire")
            }
        } catch {
            viewState = .error(AnyLocalizedError(error: error, defaultErrorDescription: "Failed to create or update scheduled tasks."))
        }
    }
    
    /// Also removes the tasks' outcomes and pending notifications.
    func removeAllTasks() throws {
        let tasks = try scheduler.queryTasks(for: Date.distantPast..<Date.distantFuture)
        try scheduler.deleteTasks(tasks)
    }
}


extension Task.Context {
    @Property(coding: .json) var questionnaire: Questionnaire?
}


extension Outcome {
    // periphery:ignore - demonstration of how to store additional context within an outcome
    @Property(coding: .json) var questionnaireResponse: QuestionnaireResponse?
}
