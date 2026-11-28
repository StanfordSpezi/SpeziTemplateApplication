//
// This source file is part of the Stanford Spezi Template Application open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Foundation
@testable import TemplateApplication
import Testing


@Suite("Template Application Tests")
struct TemplateApplicationTests {
    @Test("Contacts count")
    @MainActor
    func contactsCount() {
        #expect(Contacts(presentingAccount: .constant(true)).contacts.count == 1)
    }

    @Test("Info.plist strings are localized", arguments: ["de", "sv"])
    func infoPlistLocalization(language: String) throws {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        let healthDescription = bundle.localizedString(forKey: "NSHealthShareUsageDescription", value: nil, table: "InfoPlist")
        #expect(healthDescription != "NSHealthShareUsageDescription")
        #expect(healthDescription != Bundle.main.object(forInfoDictionaryKey: "NSHealthShareUsageDescription") as? String)
    }
}
