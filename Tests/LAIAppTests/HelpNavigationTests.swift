import Foundation
import Testing
@testable import LAIApp
import LAICore

@MainActor struct HelpNavigationTests {
    @Test func contextualHelpClearsSearchAndSharesValidDestinations() throws {
        let navigation = HelpNavigation()
        #expect(navigation.articleID == "start")
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        // Check actual UI routes so renaming an article cannot silently break a ? button.
        let source = try ["Views/ExportSheet.swift", "Views/SettingsView.swift"].map {
            try String(contentsOf: root.appendingPathComponent($0), encoding: .utf8)
        }.joined(separator: "\n")
        let pattern = #/HelpTopicButton\(topic:\s*"([^"]+)"/#
        let routes = source.matches(of: pattern).map { String($0.1) }
        #expect(Set(routes) == ["export", "settings"])
        for language in AppLanguage.allCases {
            let book = try HelpBook.load(language: language)
            for route in routes {
                navigation.query = "does not match this destination"
                navigation.show(route)
                #expect(navigation.query.isEmpty)
                #expect(book.article(navigation.articleID) != nil)
            }
        }
        navigation.show()
        #expect(navigation.articleID == "start")
    }
}
