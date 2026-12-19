import Foundation

/// Local, read-only documentation. It never opens session storage or an AI model.
public struct HelpBook: Codable, Sendable {
    public let language: String
    public let title: String
    public let categories: [HelpCategory]
    public let articles: [HelpArticle]

    public func article(_ id: String?) -> HelpArticle? {
        articles.first { $0.id == id }
    }

    public func search(_ query: String) -> [HelpArticle] {
        let words = query.split(whereSeparator: \.isWhitespace).map(String.init)
        guard !words.isEmpty else { return articles }
        return articles.filter { article in
            let text = ([article.title, article.introduction] + article.sections.flatMap {
                [$0.title ?? ""] + $0.paragraphs + $0.steps + $0.items
            }).joined(separator: " ")
            return words.allSatisfy {
                text.range(of: $0, options: [.caseInsensitive, .diacriticInsensitive],
                           locale: Locale(identifier: language)) != nil
            }
        }
    }

    public static func load(language: AppLanguage) throws -> HelpBook {
        guard let url = Bundle.module.url(forResource: "Help-" + language.rawValue,
                                          withExtension: "json", subdirectory: "Resources") else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try JSONDecoder().decode(HelpBook.self, from: Data(contentsOf: url))
    }
}

public struct HelpCategory: Codable, Sendable, Identifiable {
    public let id: String
    public let title: String
}

public struct HelpArticle: Codable, Sendable, Identifiable {
    public let id: String
    public let category: String
    public let title: String
    public let introduction: String
    public let sections: [HelpSection]
    public let related: [String]
    /// Source keys used by the interface; checked against its localization catalog.
    public let controls: [String]
}

public struct HelpSection: Codable, Sendable {
    public let title: String?
    public let paragraphs: [String]
    public let steps: [String]
    public let items: [String]
}
