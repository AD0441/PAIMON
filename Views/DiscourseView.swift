import LAICore
import SwiftUI

struct DiscourseView: View {
    var model: AppModel
    @State private var section: Section = .topics
    @State private var findings: [DiscourseFinding] = []
    @State private var topics: [DiscourseTopic] = []
    @State private var speakers: [SpeakerParticipation] = []
    @State private var processing:DiscourseProgress?
    private var stale:Bool { processing?.needsRefresh==true }
    @State private var page = 0
    @State private var topic: String?
    @State private var error: String?
    private enum Section: String, CaseIterable {
        case topics, arguments, evolution, participation, resources, questions
        var title: String {
            switch self {
            case .topics: "Mapa de temas"; case .arguments: "Mapa de argumentos"; case .evolution: "Evolución de posturas"
            case .participation: "Participación"; case .resources: "Recursos discursivos"; case .questions: "Preguntas y respuestas"
            }
        }
        var kinds: [DiscourseKind] {
            switch self {
            case .arguments: [.proposal, .argument, .objection, .answer]
            case .evolution: [.evolution]
            case .resources: [.definition, .analogy, .example, .generalization, .uncertainty, .certainty]
            case .questions: [.question, .answer]
            default: []
            }
        }
    }
    private struct Request: Hashable {
        let session: UUID?
        let revision: UUID
        let correction: UUID
        let context: String
        let tick: Int
        let section: String
        let page: Int
        let topic: String?
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Label("Análisis de discurso", systemImage: "text.bubble").font(.headline)
                Text("Interpretaciones del texto con citas verificables. Durante la sesión son provisionales; el silencio no implica aceptación ni abandono.")
                    .font(.caption).foregroundStyle(.secondary)
                HStack {
                    if model.discourseWorking {
                        ProgressView().controlSize(.small)
                        Button("Cancelar") { model.cancelDiscourse() }
                    } else {
                        Button(model.ui(processing?.canResume==true && !model.active ? "Continuar análisis":"Analizar discurso")) { model.analyzeDiscourse() }
                            .disabled(model.selected == nil || model.pressure || model.waitingForMemoryRecovery || model.summaryWorking || [.importing,.preparing,.stopping].contains(model.state) || DiscourseAnalyzer.unavailableReason != nil)
                    }
                    Spacer()
                }
                if !model.discourseStatus.isEmpty { Text(model.ui(model.discourseStatus)).font(.caption).foregroundStyle(.secondary) }
                if let reason = DiscourseAnalyzer.unavailableReason { Text(model.ui(reason)).font(.caption).foregroundStyle(.secondary) }
                if stale { Text("El texto o el contexto cambió. Actualiza el análisis antes de exportarlo.").font(.caption).foregroundStyle(.secondary) }
                if let processing,processing.total>0 {
                    VStack(alignment:.leading,spacing:5) {
                        HStack {
                            Text("\(processing.processed) de \(processing.total) fragmentos revisados")
                            Spacer(minLength:8)
                            Text(processing.fraction,format:.percent.precision(.fractionLength(0)))
                        }.font(.caption).monospacedDigit()
                        ProgressView(value:processing.fraction)
                            .accessibilityLabel(Text("Progreso del análisis de discurso"))
                        if processing.canResume && !model.discourseWorking {
                            Text("Continúa desde el avance guardado.").font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                }
                if let state=processing?.state {
                    Text(model.ui(processing?.isFinal==true ? "Análisis final del texto disponible" : model.active ? "Análisis provisional":"Análisis parcial guardado") + " · " + state.updated.formatted(date: .omitted, time: .shortened))
                        .font(.caption).foregroundStyle(.secondary)
                    if state.rejected > 0 {
                        Text("Se omitieron algunas interpretaciones sin citas verificables. Los resultados mostrados se conservan.").font(.caption).foregroundStyle(.secondary)
                    }
                }
                if let error { Text(model.ui(error)).font(.caption).foregroundStyle(.secondary) }
                Picker("Explorar", selection: $section) {
                    ForEach(Section.allCases, id: \.self) { Text(model.ui($0.title)).tag($0) }
                }.onChange(of: section) { page = 0 }
                if let topic {
                    HStack {
                        Text(topic).font(.caption)
                        Button("Quitar filtro") { self.topic = nil; page = 0 }
                    }
                }
                Divider()
                if section == .participation { participation }
                else if section == .topics {
                    if topics.isEmpty { Text("Analiza la transcripción para explorar sus temas.").foregroundStyle(.secondary) }
                    ForEach(topics) { value in
                        Button {
                            section = .arguments
                            topic = value.id
                            page = 0
                        } label: {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(value.title).fontWeight(.semibold)
                                if !value.parent.isEmpty { Text(value.parent).font(.caption).foregroundStyle(.secondary) }
                                Text("\(timestamp(value.first)) – \(timestamp(value.last)) · \(value.mentions) referencias")
                                    .font(.caption).monospacedDigit().foregroundStyle(.secondary)
                            }.frame(maxWidth: .infinity, alignment: .leading)
                        }.buttonStyle(.plain)
                        Divider()
                    }
                    HStack {
                        Button("Anteriores") { page -= 1 }.disabled(page == 0)
                        Spacer()
                        Button("Siguientes") { page += 1 }.disabled(topics.count < 80)
                    }.font(.caption)
                } else {
                    if findings.isEmpty { Text("No hay elementos con citas en esta página.").foregroundStyle(.secondary) }
                    LazyVStack(alignment: .leading, spacing: 16) {
                        ForEach(findings) { finding in
                            DiscourseRow(model: model, finding: finding, nested: false)
                        }
                    }
                    HStack {
                        Button("Anteriores") { page -= 1 }.disabled(page == 0)
                        Spacer()
                        Button("Siguientes") { page += 1 }.disabled(findings.count < 80)
                    }.font(.caption)
                }
            }.padding(16).frame(maxWidth: .infinity, alignment: .leading)
        }
        .onChange(of:model.selected) { page=0;topic=nil;processing=nil;findings=[];topics=[];speakers=[];error=nil }
        .task(id: Request(session: model.selected, revision: model.discourseRevision, correction: model.sentimentRevision, context: model.sessionContext.engineIdentifier(backend: "discourse"),
                          tick: model.active ? Int(model.elapsed / 5) : 0, section: section.rawValue, page: page, topic: topic)) {
            await reload()
        }
    }

    private var participation: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Tiempo atribuido por diarización. Los porcentajes se calculan dentro de cada fuente; los intervalos contiguos se agrupan en turnos.")
                .font(.caption).foregroundStyle(.secondary)
            if speakers.isEmpty {
                Text("No hay hablantes atribuidos. Activa Separar voces antes de capturar o importar.")
                    .foregroundStyle(.secondary)
            }
            ForEach(speakers) { speaker in
                let total = speakers.filter { $0.source == speaker.source }.reduce(0) { $0 + $1.seconds }
                VStack(alignment: .leading, spacing: 5) {
                    Text(speaker.name ?? model.ui("Hablante") + " \(speaker.number)").fontWeight(.semibold)
                    Text(model.ui(speaker.source.title)).font(.caption).foregroundStyle(.secondary)
                    ProgressView(value: speaker.seconds, total: max(1, total))
                    Text("\(timestamp(speaker.seconds)) · \(speaker.turns) turnos")
                    Text(model.ui("Promedio por turno") + ": " + timestamp(speaker.meanTurn))
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }

    private func reload() async {
        guard let session = model.selectedSession, let store = model.store else {
            processing=nil;findings=[];topics=[];speakers=[];error=nil
            return
        }
        do {
            let progress=try await store.discourseProgress(session:session.id)
            var items: [DiscourseFinding] = []
            var map: [DiscourseTopic] = []
            var participation: [SpeakerParticipation] = []
            switch section {
            case .topics: map = try await store.discourseTopics(session: session.id, limit: 80, offset: page * 80)
            case .participation: participation = try await store.participation(session: session.id)
            default: items = try await store.discourseFindings(session: session.id, kinds: section.kinds, limit: 80, offset: page * 80, topic: topic)
            }
            try Task.checkCancellation()
            guard model.selected == session.id else { return }
            processing=progress;findings=items;topics=map;speakers=participation
            error = nil
        } catch is CancellationError {
        } catch { self.error = error.localizedDescription }
    }
}

private struct DiscourseRow: View {
    var model: AppModel
    let finding: DiscourseFinding
    let nested: Bool
    @State private var expanded = false
    @State private var related: [DiscourseFinding] = []
    @State private var target: DiscourseFinding?

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(model.ui(finding.kind.title)).font(.caption.weight(.semibold))
                Spacer()
                Text(timestamp(finding.start)).font(.caption).monospacedDigit().foregroundStyle(.secondary)
            }
            Text(finding.text).textSelection(.enabled)
            if let target {
                Text(model.ui(finding.relation.title) + " · " + target.text).font(.caption).foregroundStyle(.secondary)
            }
            ForEach(Array(finding.evidence.enumerated()), id: \.offset) { _, citation in
                DisclosureGroup(timestamp(citation.start)) {
                    Text("«\(citation.quote)»").font(.caption).textSelection(.enabled)
                    Button("Ver transcripción") { Task { await model.revealTranscriptSegment(citation.segmentID) } }
                        .font(.caption)
                    if model.selectedSession?.importedFileName != nil {
                        Button("Escuchar fragmento") { Task { await model.playOriginalAudio(start: citation.start, end: citation.end) } }
                            .font(.caption).disabled(model.active)
                    }
                }.font(.caption)
            }
            if !nested, finding.kind == .proposal || finding.kind == .question {
                DisclosureGroup("Relaciones y evolución", isExpanded: $expanded) {
                    if expanded {
                        if related.isEmpty { Text("Sin respuesta o vínculo explícito encontrado en este análisis.").font(.caption).foregroundStyle(.secondary) }
                        ForEach(related) { DiscourseRow(model: model, finding: $0, nested: true) }
                    }
                }.font(.caption)
                .task(id: String(expanded)+model.discourseRevision.uuidString) {
                    guard expanded, let session = model.selected else { return }
                    related = (try? await model.store?.discourseRelated(session: session, target: finding.id)) ?? []
                }
            }
            Divider()
        }
        .task(id: finding.target) {
            target=nil
            guard let id = finding.target, let session = model.selected else { return }
            target = try? await model.store?.discourseFinding(session: session, id: id)
        }
    }
}
