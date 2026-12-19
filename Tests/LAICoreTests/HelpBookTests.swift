import Foundation
import Testing
@testable import LAICore

struct HelpBookTests {
    @Test func completeEquivalentBooksAndValidLinks() throws {
        let es = try HelpBook.load(language: .spanish)
        let en = try HelpBook.load(language: .english)
        #expect(es.language == "es")
        #expect(en.language == "en")
        #expect(es.categories.map(\.id) == en.categories.map(\.id))
        #expect(Set(es.categories.map(\.id)) == ["start", "tasks", "glossary", "problems", "data"])
        #expect(es.articles.map(\.id) == en.articles.map(\.id))
        #expect(es.article("glossary")?.sections.count == 39)
        for book in [es, en] {
            let ids = Set(book.articles.map(\.id))
            #expect(ids.count == book.articles.count)
            #expect(ids.contains("start"))
            for article in book.articles {
                #expect(book.categories.contains { $0.id == article.category })
                #expect(!article.title.isEmpty && !article.introduction.isEmpty)
                #expect(!article.sections.isEmpty)
                #expect(article.related.allSatisfy { ids.contains($0) && $0 != article.id })
                for section in article.sections {
                    let text = section.paragraphs + section.steps + section.items
                    #expect(!text.isEmpty && text.allSatisfy { !$0.isEmpty && !$0.contains("[[") })
                    // No remote images, web scripts or hidden document instructions.
                    #expect(text.allSatisfy { !$0.contains("http://") && !$0.contains("https://") })
                }
            }
        }
        for article in es.articles {
            let counterpart = try #require(en.article(article.id))
            #expect(article.category == counterpart.category)
            #expect(article.controls == counterpart.controls)
            #expect(article.related == counterpart.related)
            #expect(article.sections.count == counterpart.sections.count)
            for (a, b) in zip(article.sections, counterpart.sections) {
                #expect(a.steps.count == b.steps.count)
                #expect(a.items.count == b.items.count)
                #expect(a.paragraphs.count == b.paragraphs.count)
            }
        }
    }

    @Test func searchableTasksAccentsAndSymptoms() throws {
        let es = try HelpBook.load(language: .spanish)
        let en = try HelpBook.load(language: .english)
        #expect(es.search("cotizacion").contains { $0.id == "start" })
        #expect(es.search("COTIZACIÓN").contains { $0.id == "assistant" })
        #expect(es.search("Failed to parse").contains { $0.id == "summary-problem" })
        #expect(en.search("export report").contains { $0.id == "export" })
        #expect(en.search("embedding").contains { $0.id == "glossary" })
        #expect(en.search("zzzznotaword").isEmpty)
        #expect(es.search(" \n ").count == es.articles.count)
    }

    @Test func documentedControlsMatchTheInterfaceCatalog() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let data = try Data(contentsOf: root.appendingPathComponent("Resources/Localizable.xcstrings"))
        let catalog = try #require((JSONSerialization.jsonObject(with: data) as? [String: Any])?["strings"] as? [String: Any])
        for language in AppLanguage.allCases {
            let book = try HelpBook.load(language: language)
            for article in book.articles {
                let text = article.sections.flatMap { $0.paragraphs + $0.steps + $0.items }.joined(separator: " ")
                for key in article.controls {
                    let item = catalog[key] as? [String: Any]
                    // Proper names with no translation remain as seen on screen.
                    #expect(item != nil || key == "Google AI")
                    let localizations = item?["localizations"] as? [String: Any]
                    let english = localizations?["en"] as? [String: Any]
                    let unit = english?["stringUnit"] as? [String: Any]
                    let label = language == .english ? (unit?["value"] as? String ?? key) : key
                    #expect(text.contains("**" + label + "**"), Comment(rawValue: article.id + ": " + label))
                }
            }
        }
    }
}
