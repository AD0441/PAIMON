import LAICore
import SwiftUI

struct HelpView: View {
    let language: AppLanguage
    @Bindable var navigation: HelpNavigation
    @State private var book: HelpBook?
    @State private var failed = false

    var body: some View {
        Group {
            if let book {
                NavigationSplitView {
                    VStack(spacing: 8) {
                        TextField("Buscar en la ayuda", text: $navigation.query)
                            .textFieldStyle(.roundedBorder).padding([.horizontal, .top], 12)
                            .accessibilityIdentifier("helpSearch")
                        let matches = book.search(navigation.query)
                        List(selection: $navigation.articleID) {
                            ForEach(book.categories) { category in
                                let articles = matches.filter { $0.category == category.id }
                                if !articles.isEmpty {
                                    Section(category.title) {
                                        ForEach(articles) { article in
                                            Text(article.title).lineLimit(2).tag(article.id)
                                        }
                                    }
                                }
                            }
                        }.listStyle(.sidebar)
                        if matches.isEmpty {
                            Text("Sin resultados. Prueba otra palabra.")
                                .font(.caption).foregroundStyle(.secondary).padding(12)
                        }
                    }.navigationSplitViewColumnWidth(min: 210, ideal: 255, max: 340)
                } detail: {
                    if let article = book.article(navigation.articleID) {
                        HelpArticleView(article: article, book: book, navigation: navigation)
                    }
                }
            } else if failed {
                ContentUnavailableView("No se pudo abrir la ayuda", systemImage: "book.closed",
                                       description: Text("Vuelve a abrir la ayuda. Si el problema continúa, reinstala PAIMON; tus sesiones se guardan por separado."))
            } else { ProgressView() }
        }
        .navigationTitle(book?.title ?? (language == .english ? "PAIMON Help" : "Ayuda de PAIMON"))
        .frame(minWidth: 740, minHeight: 520)
        .task(id: language) {
            do { book = try HelpBook.load(language: language); failed = false }
            catch { book = nil; failed = true }
        }
    }
}

private struct HelpArticleView: View {
    let article: HelpArticle
    let book: HelpBook
    @Bindable var navigation: HelpNavigation

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(article.title).font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                Text(article.introduction).font(.title3).foregroundStyle(.secondary)
                ForEach(Array(article.sections.enumerated()), id: \.offset) { _, section in
                    VStack(alignment: .leading, spacing: 10) {
                        if let title = section.title {
                            Text(title).font(.title2.bold()).accessibilityAddTraits(.isHeader)
                        }
                        ForEach(Array(section.paragraphs.enumerated()), id: \.offset) { _, paragraph in
                            markdown(paragraph)
                        }
                        ForEach(Array(section.steps.enumerated()), id: \.offset) { index, step in
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                Text("\(index + 1).").monospacedDigit().foregroundStyle(.secondary)
                                    .frame(minWidth: 22, alignment: .trailing)
                                markdown(step).frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        ForEach(Array(section.items.enumerated()), id: \.offset) { _, item in
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                Text("•").foregroundStyle(.secondary)
                                markdown(item).frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }
                }
                if !article.related.isEmpty {
                    Divider()
                    Text("También te puede servir").font(.headline)
                    ForEach(article.related, id: \.self) { id in
                        if let target = book.article(id) {
                            Button { navigation.show(id) } label: {
                                Label(target.title, systemImage: "arrow.right.circle")
                            }.buttonStyle(.link)
                        }
                    }
                }
            }
            .textSelection(.enabled)
            .frame(maxWidth: 720, alignment: .leading).frame(maxWidth: .infinity, alignment: .leading)
            .padding(28)
        }.id(article.id) // Start a newly selected article at its beginning.
    }

    private func markdown(_ text: String) -> Text {
        Text((try? AttributedString(markdown: text,
              options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))) ?? AttributedString(text))
    }
}

/// Contextual entry points share the same window and never invoke inference.
struct HelpTopicButton: View {
    let topic: String
    let label: String
    @Environment(HelpNavigation.self) private var navigation
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button {
            navigation.show(topic)
            openWindow(id: HelpNavigation.windowID)
        } label: { Image(systemName: "questionmark.circle") }
            .buttonStyle(.borderless).help(label).accessibilityLabel(label)
    }
}

struct PaimonHelpCommands: Commands {
    let model: AppModel
    let navigation: HelpNavigation
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandGroup(replacing: .help) {
            Button(model.ui("Ayuda de PAIMON")) {
                navigation.show()
                openWindow(id: HelpNavigation.windowID)
            }.keyboardShortcut("?", modifiers: .command)
        }
    }
}
