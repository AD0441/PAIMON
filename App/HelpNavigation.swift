import Observation

@MainActor @Observable
final class HelpNavigation {
    static let windowID = "paimon-help"
    var articleID: String? = "start"
    var query = ""

    func show(_ article: String = "start") {
        articleID = article
        query = ""
    }
}
