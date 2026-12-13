import Foundation
import CSQLite
import Testing
@testable import LAIApp
import LAICore

actor ControlledSummary:SummarizationEngine {
    enum Outcome:String,CaseIterable,Sendable { case unavailable,success,failure }
    let outcome:Outcome
    let pauseOnFirstCall:Bool
    private var entered=false
    private var observer:CheckedContinuation<Void,Never>?
    private var suspended:CheckedContinuation<Void,Never>?
    private(set) var unloads=0
    init(_ outcome:Outcome,pauseOnFirstCall:Bool=true) {
        self.outcome=outcome
        self.pauseOnFirstCall=pauseOnFirstCall
    }
    private func suspend() async {
        await withCheckedContinuation { continuation in
            suspended=continuation; entered=true; observer?.resume(); observer=nil
        }
    }
    func waitForEntry() async {
        if entered { return }
        await withCheckedContinuation { observer=$0 }
    }
    func release() { suspended?.resume(); suspended=nil }
    func availability(locale:String) async -> String? {
        if outcome == .unavailable { await suspend(); return "Motor no disponible en esta prueba" }
        return nil
    }
    func summarize(segments:[TranscriptSegment],previous:[Finding],final:Bool,locale:String) async throws -> [Finding] {
        if pauseOnFirstCall && !entered { await suspend() }
        if outcome == .failure { throw LAIError.message("Error controlado de la sesión anterior") }
        guard let first=segments.first else { return previous }
        return [Finding(kind:.overview,text:first.text,segmentID:first.id,quote:first.text,start:first.start,end:first.end)]
    }
    func unload() { unloads += 1 }
}

private actor PartialFailureSummary:SummarizationEngine {
    var calls=0
    nonisolated func processingVersion() -> Int { 4 }
    func availability(locale:String) -> String? { nil }
    func summarize(segments:[TranscriptSegment],previous:[Finding],final:Bool,locale:String) throws -> [Finding] {
        calls += 1
        guard calls==1,let first=segments.first else { throw SummaryResponseError.rejected(.overviewLength,actualCharacters:700) }
        return [Finding(kind:.overview,text:"Se revisó el presupuesto del laboratorio.",segmentID:first.id,quote:first.text,start:first.start,end:first.end)]
    }
    func unload() {}
}

private actor RecoveryProbeEngine:SummarizationEngine {
    let available:Bool
    init(available:Bool) { self.available=available }
    func availability(locale:String) -> String? { available ? nil:"Motor no disponible en esta prueba" }
    func summarize(segments:[TranscriptSegment],previous:[Finding],final:Bool,locale:String) -> [Finding] {
        guard let first=segments.first else { return previous }
        return [Finding(kind:.overview,text:first.text,segmentID:first.id,quote:first.text,start:first.start,end:first.end)]
    }
    func unload() {}
}

@MainActor
private struct ModelFixture {
    let directory=FileManager.default.temporaryDirectory.appendingPathComponent("PAIMON-AppTests-\(UUID())")
    let suite="PAIMON-AppTests-\(UUID())"
    let defaults:UserDefaults
    let store:SessionStore
    init() throws { defaults=try #require(UserDefaults(suiteName:suite)); store=try SessionStore(directory:directory) }
    func clean() { defaults.removePersistentDomain(forName:suite); try? FileManager.default.removeItem(at:directory) }
    func model(engine:ControlledSummary?=nil,pressureRetryInterval:Duration = .milliseconds(40)) -> AppModel {
        let factory:(@MainActor (Session?) -> any SummarizationEngine)?
        if let engine { factory={ _ in engine } } else { factory=nil }
        return AppModel(store:store,preferences:defaults,summaryEngine:factory,pressureRetryInterval:pressureRetryInterval)
    }
    func session(_ title:String) async throws -> Session {
        var session=Session(title:title,settings:AppSettings()); session.status="stopped"
        try await store.save(session)
        try await store.append(TranscriptSegment(sessionID:session.id,source:.file,start:0,end:8,text:"Acordamos revisar el presupuesto de \(title) antes de comprar los equipos."))
        return session
    }
}

@Suite(.serialized,.timeLimit(.minutes(1))) @MainActor
struct AppModelTests {
    @Test(arguments:ControlledSummary.Outcome.allCases)
    func summaryCompletionDoesNotReplaceAnotherSessionsStatus(_ outcome:ControlledSummary.Outcome) async throws {
        let fixture=try ModelFixture(); defer { fixture.clean() }
        let a=try await fixture.session("Laboratorio"),b=try await fixture.session("Biblioteca")
        let engine=ControlledSummary(outcome),model=fixture.model(engine:engine)
        await model.select(a.id)
        let pending=Task { await model.updateSummary(final:true) }
        await engine.waitForEntry()
        await model.select(b.id)
        let expected=model.summaryStatus
        await engine.release(); await pending.value
        #expect(model.selected==b.id)
        #expect(model.summaryStatus==expected)
        #expect(model.findings.isEmpty)
        #expect(await engine.unloads==1)
        #expect(model.summaryWorking==false)
    }

    @Test(arguments:[CaptureState.importing,.stopping])
    func pendingSummaryResumesWhenPressureNormalizesBeforeIdle(_ busyState:CaptureState) async throws {
        let fixture=try ModelFixture()
        defer { fixture.clean() }
        let session=try await fixture.session("Laboratorio")
        try await fixture.store.requestFinalSummary(session:session.id)
        let engine=ControlledSummary(.success,pauseOnFirstCall:false)
        let model=fixture.model(engine:engine)
        await model.select(session.id)
        model.state=busyState
        model.memoryPressureChanged(.warning)
        model.memoryPressureChanged(.normal)
        #expect(try await fixture.store.pendingFinalSession()?.id==session.id)
        #expect(model.summaryWorking==false)

        model.state = .idle
        await model.waitForSummaryRecovery()
        #expect(try await fixture.store.pendingFinalSession()==nil)
        #expect(try await fixture.store.latestSummary(session:session.id)?.isFinal==true)
        #expect(try await fixture.store.segments(session:session.id).count==1)
    }

    @Test func finalRecoveryAttemptsJobsBeyondTheFirstPageDespiteOlderUnavailableProviders() async throws {
        let fixture=try ModelFixture();defer{fixture.clean()}
        var queued:[Session]=[]
        for index in 0..<55 {
            let record=try await fixture.session("Recuperación \(index)")
            try await fixture.store.requestFinalSummary(session:record.id)
            queued.append(record)
        }
        let last=try #require(queued.last)
        var attempted:[UUID]=[]
        let model=AppModel(store:fixture.store,preferences:fixture.defaults,summaryEngine:{ record in
            if let record { attempted.append(record.id) }
            return RecoveryProbeEngine(available:record?.id==last.id)
        })
        await model.select(last.id)
        await model.finishTranscript(last,requestSummary:true)
        await model.waitForSummaryRecovery()
        #expect(attempted.count==55)
        #expect(Set(attempted)==Set(queued.map(\.id)))
        #expect(try await fixture.store.latestSummary(session:last.id)?.isFinal==true)
        #expect(try await !fixture.store.processingProgress(session:last.id).finalQueued)
        #expect(try await fixture.store.pendingFinalSession() != nil)
    }

    @Test func newPressureWarningCancelsScheduledRecovery() async throws {
        let fixture=try ModelFixture()
        defer { fixture.clean() }
        let session=try await fixture.session("Laboratorio")
        try await fixture.store.requestFinalSummary(session:session.id)
        let engine=ControlledSummary(.success,pauseOnFirstCall:false)
        let model=fixture.model(engine:engine)
        await model.select(session.id)

        model.memoryPressureChanged(.warning)
        model.memoryPressureChanged(.normal)
        #expect(model.waitingForMemoryRecovery)
        #expect(model.canStartAudio)
        model.memoryPressureChanged(.warning)
        #expect(!model.waitingForMemoryRecovery)
        try await Task.sleep(for:.milliseconds(80))
        #expect(try await fixture.store.latestSummary(session:session.id)==nil)
        #expect(try await fixture.store.processingProgress(session:session.id).finalQueued)

        model.memoryPressureChanged(.normal)
        await model.waitForSummaryRecovery()
        #expect(try await fixture.store.latestSummary(session:session.id)?.isFinal==true)
        #expect(try await fixture.store.pendingFinalSession()==nil)
    }

    @Test func manualFinalSummaryPersistsBeforeInferenceAndSurvivesFailure() async throws {
        let fixture=try ModelFixture()
        defer { fixture.clean() }
        let session=try await fixture.session("Laboratorio")
        let engine=ControlledSummary(.failure)
        let model=fixture.model(engine:engine)
        await model.select(session.id)

        let attempt=Task { await model.updateSummary(final:true) }
        await engine.waitForEntry()
        #expect(try await fixture.store.processingProgress(session:session.id).finalQueued)
        await engine.release()
        await attempt.value
        #expect(try await fixture.store.pendingFinalSession()?.id==session.id)
        #expect(try await fixture.store.latestSummary(session:session.id)==nil)

        let retry=fixture.model(engine:ControlledSummary(.success,pauseOnFirstCall:false))
        await retry.select(session.id)
        await retry.updateSummary(final:true)
        #expect(try await fixture.store.latestSummary(session:session.id)?.isFinal==true)
        #expect(try await fixture.store.pendingFinalSession()==nil)
    }

    @Test func laterSummaryFailureShowsAlreadyCommittedPartialWithoutAdvancingPastFailure() async throws {
        let fixture=try ModelFixture(); defer { fixture.clean() }
        let session=try await fixture.session("Laboratorio")
        for i in 0..<2 {
            try await fixture.store.append(TranscriptSegment(sessionID:session.id,source:.file,start:Double(20+i*20),end:Double(30+i*20),text:String(repeating:"La biblioteca revisará el catálogo digital. ",count:40)))
        }
        let engine=PartialFailureSummary()
        let model=AppModel(store:fixture.store,preferences:fixture.defaults,summaryEngine:{ _ in engine })
        await model.select(session.id)
        await model.updateSummary(final:true)
        let partial=try #require(try await fixture.store.latestSummary(session:session.id))
        #expect(partial.isFinal==false)
        #expect(model.hasSummaryToCopy==true)
        #expect(model.findings.contains{$0.kind == .overview})
        #expect(model.summaryStatus.contains("extensión admitida"))
        #expect(model.processingProgress.pendingSegments>0)
        #expect(try await fixture.store.pendingFinalSession()?.id==session.id)
        #expect(model.summaryWorking==false)
        #expect(await engine.calls==2)
    }

    @Test func deletingCurrentSessionClearsSelectionAndSearchWithoutRemovingOtherSessions() async throws {
        let fixture=try ModelFixture()
        defer { fixture.clean() }
        let deleted=try await fixture.session("Laboratorio")
        let retained=try await fixture.session("Biblioteca")
        let model=fixture.model()
        model.current=deleted
        await model.select(deleted.id)
        model.globalSearchMode=true
        model.globalQuery="revisar"
        await model.searchAllTranscripts()
        #expect(Set(model.searchHits.map(\.sessionID))==[deleted.id,retained.id])

        await model.delete(deleted)
        #expect(model.current==nil)
        #expect(model.selected==nil)
        #expect(fixture.defaults.string(forKey:"lastSelectedSession")==nil)
        #expect(model.searchHits.map(\.sessionID)==[retained.id])
        #expect(try await fixture.store.sessions().map(\.id)==[retained.id])
    }

    @Test func deletionClearsPresentationAndWarnsWhenCommittedCleanupIsDeferred() async throws {
        let fixture=try ModelFixture();defer{fixture.clean()}
        let session=try await fixture.session("Limpieza pendiente")
        let model=fixture.model();await model.select(session.id)
        let folder=fixture.directory.appendingPathComponent(session.id.uuidString)
        try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
        try Data([1,2,3]).write(to:folder.appendingPathComponent("system.caf"))
        var reader:OpaquePointer?
        #expect(sqlite3_open(fixture.directory.appendingPathComponent("sessions.sqlite").path,&reader)==SQLITE_OK)
        defer { sqlite3_exec(reader,"ROLLBACK",nil,nil,nil);sqlite3_close(reader) }
        #expect(sqlite3_exec(reader,"BEGIN; SELECT data FROM sessions",nil,nil,nil)==SQLITE_OK)
        await model.delete(session)
        #expect(model.selected==nil)
        #expect(!model.sessions.contains{$0.id==session.id})
        #expect(model.message?.contains("limpieza pendiente")==true)
        #expect(try await fixture.store.session(id:session.id)==nil)
        #expect(try await fixture.store.pendingSessionDeletionCount()==1)
        #expect(sqlite3_exec(reader,"ROLLBACK",nil,nil,nil)==SQLITE_OK)
        let reopened=try SessionStore(directory:fixture.directory)
        #expect(try await reopened.pendingSessionDeletionCount()==0)
    }

    @Test func followUpPaginatesTheFilteredRegisterAndRetainsEvidence() async throws {
        let fixture=try ModelFixture()
        defer { fixture.clean() }
        let session=try await fixture.session("Nueva sesión")
        func finding(_ kind:FindingKind,_ index:Int) -> Finding {
            Finding(kind:kind,text:"\(kind.rawValue) \(index)",segmentID:"file-\(index*1000)",
                    quote:"Evidencia \(index)",start:Double(index),end:Double(index)+0.5)
        }
        let unrelated=(1...120).map { finding(.idea,$0) }
        let decisions=[finding(.decision,121)]
        var tasks=(122...241).map { finding(.task,$0) }
        tasks[0].text="Enviar informe"
        tasks[0].owner="Ana"
        tasks[1].text="Enviar informe"
        tasks[1].owner="María"
        let question=finding(.question,242)
        let topic=Finding(kind:.topic,text:"Presupuesto",segmentID:"file-0",quote:"presupuesto",start:0,end:1)
        let overview=finding(.overview,0)
        try await fixture.store.save(SummarySnapshot(sessionID:session.id,throughRow:1,isFinal:true,
                                                    findings:[topic,overview]+unrelated+decisions+tasks+[question],
                                                    processingVersion:4))
        let model=fixture.model()
        await model.select(session.id)
        #expect(model.report?.sections.map(\.kind)==[.overview,.points])
        model.reportPresentation = .followUp
        #expect(model.reportLoading)
        await model.loadFindings()

        #expect(model.report?.title=="Presupuesto")
        #expect(model.report?.sections.map(\.kind)==[.decisions,.tasks])
        #expect(model.report?.evidence.count==120)
        #expect(model.report?.evidence.filter { $0.finding.text=="Enviar informe" }.map(\.owner)==["Ana","María"])
        #expect(model.moreFindings)
        #expect(model.hasSummaryToCopy)
        await model.loadFindings(page:1)

        #expect(model.report?.sections.map(\.kind)==[.tasks,.questions])
        #expect(model.report?.evidence.last?.sources==question.evidence)
        #expect(!model.moreFindings)
        model.reportPresentation = .complete
        await model.loadFindings()
        #expect(model.findingPage==0)
        #expect(model.report?.sections.map(\.kind)==[.overview,.points])
    }

    @Test func transcriptFinishesBeforeItsBackgroundSummary() async throws {
        let fixture=try ModelFixture()
        defer { fixture.clean() }
        let session=try await fixture.session("Laboratorio")
        let engine=ControlledSummary(.success)
        let model=fixture.model(engine:engine)
        await model.select(session.id)
        model.state = .stopping

        await model.finishTranscript(session,requestSummary:true)
        #expect(model.state == .idle)
        #expect(model.statusTitle=="Transcripción lista")
        #expect(try await fixture.store.processingProgress(session:session.id).finalQueued)
        #expect(try await fixture.store.latestSummary(session:session.id)==nil)

        await engine.waitForEntry()
        #expect(model.summaryWorking)
        #expect(!model.canStartAudio)
        await engine.release()
        await model.waitForSummaryRecovery()
        #expect(try await fixture.store.latestSummary(session:session.id)?.isFinal==true)
        #expect(try await fixture.store.pendingFinalSession()==nil)
    }

    @Test func checkingAvailabilityPreservesStoredSummaryStatus() async throws {
        let fixture=try ModelFixture(); defer { fixture.clean() }
        let session=try await fixture.session("Biblioteca"),engine=ControlledSummary(.unavailable)
        let model=fixture.model(engine:engine)
        await model.select(session.id); model.summaryStatus="Síntesis final guardada"
        let checking=Task { await model.checkAvailability() }
        await engine.waitForEntry(); await engine.release(); await checking.value
        #expect(model.summaryStatus=="Síntesis final guardada")
        #expect(model.summaryAvailability=="Motor no disponible en esta prueba")
        #expect(await engine.unloads==1)
    }

    @Test func searchKeepsSummaryBookmarksAndEvidenceNavigation() async throws {
        let fixture=try ModelFixture(); defer { fixture.clean() }
        let session=try await fixture.session("Laboratorio"),model=fixture.model()
        let bookmark=SessionBookmark(sessionID:session.id,time:3,segmentID:nil)
        try await fixture.store.save(bookmark)
        await model.select(session.id); model.summaryStatus="Resumen guardado"
        model.transcriptSearch="presupuesto"; await model.filterTranscript()
        #expect(model.segments.count==1)
        #expect(model.bookmarks.map(\.id)==[bookmark.id])
        #expect(model.summaryStatus=="Resumen guardado")
        let segment=try #require(model.segments.first)
        await model.revealTranscriptSegment(segment.id)
        let window=model.segments
        await model.filterTranscript()
        #expect(model.transcriptTarget==segment.id)
        #expect(model.segments==window)
        model.newSession()
        #expect(model.canLoadEarlier==false); #expect(model.transcriptSearch.isEmpty)
        #expect(model.sessionContext.isEmpty); #expect(model.selected==nil)
    }

    @Test func cancelledSearchDoesNotReplaceVisibleTranscript() async throws {
        let fixture=try ModelFixture(); defer { fixture.clean() }
        let session=try await fixture.session("Laboratorio"),model=fixture.model()
        await model.select(session.id)
        let visible=model.segments
        model.transcriptSearch="sin coincidencias"
        let search=Task { await model.filterTranscript() }; search.cancel(); await search.value
        #expect(model.segments==visible)
    }

    @Test(arguments:AppPalette.allCases)
    func palettePersistsWithoutChangingPrivateEnginePreferences(_ palette:AppPalette) throws {
        let fixture=try ModelFixture(); defer { fixture.clean() }
        let model=fixture.model(); model.settings.colorPalette=palette
        let restored=AppSettings.load(from:fixture.defaults)
        #expect(restored.colorPalette==palette)
        #expect(restored.googleEnabled != true)
        #expect(restored.saveAudio==false)
        var legacy=try #require(try JSONSerialization.jsonObject(with:JSONEncoder().encode(restored)) as? [String:Any])
        legacy.removeValue(forKey:"colorPalette")
        let decoded=try JSONDecoder().decode(AppSettings.self,from:JSONSerialization.data(withJSONObject:legacy))
        #expect(decoded.colorPalette==nil)
    }

    @Test(arguments:AppLanguage.allCases)
    func interfaceLanguageKeepsRecognitionAndSessionSettings(_ language:AppLanguage) throws {
        let fixture=try ModelFixture(); defer { fixture.clean() }
        let model=fixture.model(); model.settings.locale="es-ES"; model.settings.interfaceLanguage=language
        let restored=AppSettings.load(from:fixture.defaults)
        #expect(restored.interfaceLanguage==language)
        #expect(restored.locale=="es-ES")
        #expect(restored.forNewSession().locale=="es-ES")
        #expect(restored.googleEnabled != true)
        var legacy=try #require(try JSONSerialization.jsonObject(with:JSONEncoder().encode(restored)) as? [String:Any])
        legacy.removeValue(forKey:"interfaceLanguage")
        #expect(try JSONDecoder().decode(AppSettings.self,from:JSONSerialization.data(withJSONObject:legacy)).interfaceLanguage==nil)
    }

    @Test func localizedCatalogPreservesFormatArguments() throws {
        let root=URL(fileURLWithPath:#filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let object=try #require(try JSONSerialization.jsonObject(with:Data(contentsOf:root.appendingPathComponent("Resources/Localizable.xcstrings"))) as? [String:Any])
        let strings=try #require(object["strings"] as? [String:[String:Any]])
        let format=try NSRegularExpression(pattern:"%(?:[0-9]+\\$)?(?:lld|ld|d|@|[0-9.]*f)")
        func placeholders(_ value:String) -> [String] {
            format.matches(in:value,range:NSRange(value.startIndex...,in:value)).compactMap{Range($0.range,in:value).map{String(value[$0])}}.sorted()
        }
        #expect(strings.count>=230)
        for (key,entry) in strings {
            let localizations=try #require(entry["localizations"] as? [String:[String:Any]])
            let unit=try #require(localizations["en"]?["stringUnit"] as? [String:String])
            let value=try #require(unit["value"])
            #expect(value.isEmpty==false)
            #expect(placeholders(key)==placeholders(value),"Formato de \(key)")
        }
    }
    @Test func memoryPressureEscalatesWithoutLosingCriticalStateAndRespectsRecovery() async throws {
        let fixture=try ModelFixture()
        defer { fixture.clean() }
        let model=fixture.model()
        model.memoryPressureChanged(.warning)
        #expect(model.pressure && model.memoryPressureLevel == .warning)
        model.memoryPressureChanged(.critical)
        #expect(model.pressure && model.memoryPressureLevel == .critical)
        model.memoryPressureChanged(.normal)
        #expect(!model.pressure && model.waitingForMemoryRecovery)
        model.memoryPressureChanged(.critical)
        #expect(model.pressure && !model.waitingForMemoryRecovery)
        model.memoryPressureChanged(.normal)
        await model.waitForSummaryRecovery()
        #expect(!model.pressure && !model.waitingForMemoryRecovery)
    }

}
