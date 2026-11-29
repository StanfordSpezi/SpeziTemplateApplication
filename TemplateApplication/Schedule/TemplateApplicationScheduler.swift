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
        // When the app requires an account, the schedule belongs to the signed-in user:
        // `TemplateApplicationStandard` creates it when a user signs in and removes it when they sign out.
        if !FeatureFlags.accountRequired {
            createOrUpdateTasks()
        }
    }
    
    /// Creates or updates the app's scheduled tasks.
    ///
    /// Add new tasks here; nothing else needs to change for them to be created when a user signs in and removed when they sign out.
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
    
    /// Removes all scheduled tasks, their recorded outcomes, and their pending notifications.
    ///
    /// Removing every task, not just the ones created in ``createOrUpdateTasks()``, ensures nothing from a previous user remains.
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
