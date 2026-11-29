//
// This source file is part of the Stanford Spezi Template Application open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

@preconcurrency import FirebaseAuth
@preconcurrency import FirebaseFirestore
@preconcurrency import FirebaseStorage
import HealthKitOnFHIR
import OSLog
@preconcurrency import PDFKit.PDFDocument
import Spezi
import SpeziAccount
import SpeziConsent
import SpeziFirebaseAccount
import SpeziFirestore
import SpeziHealthKit
import SpeziQuestionnaire
import SwiftUI


actor TemplateApplicationStandard: Standard,
                                   EnvironmentAccessible,
                                   HealthKitConstraint,
                                   AccountNotifyConstraint {
    @Application(\.logger) private var logger

    @Dependency(Account.self) private var account: Account? // optional, as Firebase might be disabled
    @Dependency(FirebaseConfiguration.self) private var configuration
    @Dependency(TemplateApplicationScheduler.self) private var scheduler
    
    
    init() {}
    
    
    @MainActor
    func configure() {
        // Spezi configures the standard after all modules, so the account service has already restored a saved session.
        // If there is no signed-in user, remove anything left from a previous one, e.g., if the app was terminated during a logout.
        // Before the device is first unlocked after a restart, the saved session can't be read and a signed-in user would look signed out,
        // so skip the check then; the next launch runs it.
        guard UIApplication.shared.isProtectedDataAvailable else {
            return
        }
        Task {
            await resetUserContextIfSignedOut()
        }
    }
    
    
    func handleNewSamples<Sample>(_ addedSamples: some Collection<Sample>, ofType sampleType: SampleType<Sample>) async {
        for sample in addedSamples {
            if FeatureFlags.disableFirebase {
                logger.debug("Received new HealthKit sample: \(sample)")
                return
            }
            
            do {
                try await healthKitDocument(for: sampleType, sampleId: sample.id)
                    .setData(from: sample.resource())
            } catch {
                logger.error("Could not store HealthKit sample: \(error)")
            }
        }
    }
    
    func handleDeletedObjects<Sample>(_ deletedObjects: some Collection<HKDeletedObject>, ofType sampleType: SampleType<Sample>) async {
        for object in deletedObjects {
            if FeatureFlags.disableFirebase {
                logger.debug("Received new removed healthkit sample with id \(object.uuid)")
                return
            }
            
            do {
                try await healthKitDocument(for: sampleType, sampleId: object.uuid).delete()
            } catch {
                logger.error("Could not remove HealthKit sample: \(error)")
            }
        }
    }
    
    // periphery:ignore:parameters isolation
    func add(
        response: ModelsR4.QuestionnaireResponse,
        for questionnaire: ModelsR4.Questionnaire,
        isolation: isolated (any Actor)? = #isolation
    ) async {
        let responseId = response.identifier?.value?.value?.string ?? UUID().uuidString
        let questionnaireId = questionnaire.id?.value?.string
        
        if FeatureFlags.disableFirebase {
            let jsonRepresentation = (try? String(data: JSONEncoder().encode(response), encoding: .utf8)) ?? ""
            await logger.debug("Received questionnaire response \(jsonRepresentation) for questionnaire: \(questionnaireId ?? "unkown")")
            return
        }
        
        do {
            let collection = if let questionnaireId = questionnaireId {
                "QuestionnaireResponses_\(questionnaireId)"
            } else {
                "QuestionnaireResponses"
            }
            try await configuration.userDocumentReference
                .collection(collection)
                .document(responseId)
                .setData(from: response)
        } catch {
            await logger.error("Could not store questionnaire response: \(error)")
        }
    }
    
    private func healthKitDocument(for sampleType: SampleType<some Any>, sampleId uuid: UUID) async throws -> FirebaseFirestore.DocumentReference {
        try await configuration.userDocumentReference
            .collection("Observations_\(sampleType.displayTitle.replacingOccurrences(of: "\\s", with: "", options: .regularExpression))")
            .document(uuid.uuidString)
    }
    
    func respondToEvent(_ event: AccountNotifications.Event) async {
        switch event {
        case let .deletingAccount(accountId):
            do {
                try await configuration.userDocumentReference(for: accountId).delete()
            } catch {
                logger.error("Could not delete user document: \(error)")
            }
        case .associatedAccount:
            // A user signed in, or a saved session was restored at launch.
            await scheduler.createOrUpdateTasks()
        case .disassociatingAccount:
            // The user signed out, or their account was deleted.
            await resetUserContext()
        case .detailsChanged:
            break
        }
    }
    
    private func resetUserContextIfSignedOut() async {
        guard FeatureFlags.accountRequired else {
            return
        }
        // Only reset if both Firebase and the account agree that no one is signed in.
        let firebaseSignedIn = await MainActor.run { Auth.auth().currentUser != nil }
        let accountSignedIn = await account?.signedIn ?? false
        guard !firebaseSignedIn && !accountSignedIn else {
            return
        }
        await resetUserContext()
    }
    
    /// Removes everything that belongs to the signed-out user.
    ///
    /// Removes the user's scheduled tasks, including their outcomes and pending notifications, and shows the onboarding flow again,
    /// so whoever signs in next goes through the full onboarding, including consent, for their account.
    private func resetUserContext() async {
        guard FeatureFlags.accountRequired else {
            return
        }
        do {
            try await scheduler.removeAllTasks()
        } catch {
            logger.error("Could not remove the scheduled tasks: \(error)")
        }
        await MainActor.run {
            UserDefaults.standard.set(false, forKey: StorageKeys.onboardingFlowComplete)
        }
    }
    
    /// Stores the given consent form in the user's document directory with a unique timestamped filename.
    ///
    /// - Parameter consent: The consent form's data to be stored as a `PDFDocument`.
    func store(consent: ConsentDocument) async throws {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HHmmss"
        let dateString = formatter.string(from: Date())
        let exportOptions = ConsentDocument.ExportConfiguration(paperSize: .usLetter)
        
        guard !FeatureFlags.disableFirebase else {
            guard let basePath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
                logger.error("Could not create path for writing consent form to user document directory.")
                return
            }
            
            let filePath = basePath.appending(path: "consentForm_\(dateString).pdf")
            try await consent.export(using: exportOptions).pdf.write(to: filePath)
            
            return
        }
        
        do {
            guard let consentPDFData = try? await consent.export(using: exportOptions).pdf.dataRepresentation() else {
                logger.error("Could not store consent form.")
                return
            }
            
            let metadata = StorageMetadata()
            metadata.contentType = "application/pdf"
            _ = try await configuration.userBucketReference
                .child("consent/\(dateString).pdf")
                .putDataAsync(consentPDFData, metadata: metadata) { @Sendable _ in }
        } catch {
            logger.error("Could not store consent form: \(error)")
        }
    }
}
