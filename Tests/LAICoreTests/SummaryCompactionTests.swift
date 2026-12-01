import Foundation
import Testing
@testable import LAICore

private struct CompactionFixture {
    let directory:URL
    let store:SessionStore
    let session:Session
    let segments:[TranscriptSegment]
    var sources:[SummarySource] { segments.map(SummarySource.init) }
    init(count:Int=4) async throws {
        directory=FileManager.default.temporaryDirectory.appendingPathComponent("paimon-compaction-\(UUID())")
        store=try SessionStore(directory:directory)
        var record=Session(title:"Compactación sintética",settings:AppSettings());record.status="completed";session=record
        segments=(0..<count).map { .init(sessionID:record.id,source:.file,start:Double($0*10),end:Double($0*10+8),text:"La biblioteca prepara un catálogo digital para consultar libros durante la fase \($0).") }
        try await store.save(session)
        for value in segments { try await store.append(value) }
    }
    func clean() { try? FileManager.default.removeItem(at:directory) }
}
private actor ReductionCounter {
    private(set) var calls=0
    func generate(_ sources:[SummarySource]) -> [Finding] {
        calls += 1
        let refs=sources.flatMap(\.evidence)
        return [Finding(kind:.overview,text:"La biblioteca prepara un catálogo digital para consultar los libros.",segmentID:refs[0].segmentID,quote:refs[0].quote,start:refs[0].start,end:refs[0].end,additionalEvidence:Array(refs.dropFirst()))]
    }
}

@Test func compactionSurvivesReopenAndDoesNotGenerateTheSameGroupTwice() async throws {
    let fixture=try await CompactionFixture();defer{fixture.clean()}
    let counter=ReductionCounter(),sources=fixture.sources
    let cache=SessionSummaryCompactionCache(store:fixture.store,session:fixture.session.id)
    let first=try await SummaryCompaction.resolve(sources:sources,namespace:"pipeline-v1/es",cache:cache) { await counter.generate(sources) }
    let reopened=try SessionStore(directory:fixture.directory)
    let second=try await SummaryCompaction.resolve(sources:sources,namespace:"pipeline-v1/es",cache:SessionSummaryCompactionCache(store:reopened,session:fixture.session.id)) { await counter.generate(sources) }
    #expect(first.reused==false && second.reused)
    #expect(first.findings==second.findings)
    #expect(await counter.calls==1)
    #expect(try await reopened.summaryCompactionCount(session:fixture.session.id)==1)
}

@Test func completedCompactionIsReusedAfterALaterGroupFails() async throws {
    let fixture=try await CompactionFixture();defer{fixture.clean()}
    let counter=ReductionCounter(),a=Array(fixture.sources.prefix(2)),b=Array(fixture.sources.suffix(2))
    let cache=SessionSummaryCompactionCache(store:fixture.store,session:fixture.session.id)
    _=try await SummaryCompaction.resolve(sources:a,namespace:"pipeline",cache:cache) { await counter.generate(a) }
    await #expect(throws:LAIError.self) {
        _=try await SummaryCompaction.resolve(sources:b,namespace:"pipeline",cache:cache) { throw LAIError.message("Synthetic interrupted reduction") }
    }
    let retryCounter=ReductionCounter()
    let reopened=try SessionStore(directory:fixture.directory)
    let retryCache=SessionSummaryCompactionCache(store:reopened,session:fixture.session.id)
    let saved=try await SummaryCompaction.resolve(sources:a,namespace:"pipeline",cache:retryCache) { await retryCounter.generate(a) }
    _=try await SummaryCompaction.resolve(sources:b,namespace:"pipeline",cache:retryCache) { await retryCounter.generate(b) }
    #expect(saved.reused)
    #expect(await retryCounter.calls==1)
    #expect(try await reopened.summaryCompactionCount(session:fixture.session.id)==2)
}

@Test func compactionKeyIncludesConfigurationTextClocksAndQuotes() async throws {
    let fixture=try await CompactionFixture();defer{fixture.clean()}
    let sources=fixture.sources
    let key=try SummaryCompaction.key(sources:sources,namespace:"locale/template/context-v1")
    #expect(try key==SummaryCompaction.key(sources:sources,namespace:"locale/template/context-v1"))
    var changedText=sources;changedText[0] = .init(text:changedText[0].text+" Cambio.",evidence:changedText[0].evidence)
    var changedClock=sources;var refs=changedClock[0].evidence;refs[0].start += 1;changedClock[0] = .init(text:changedClock[0].text,evidence:refs)
    var changedQuote=sources;var quotations=changedQuote[0].evidence;quotations[0].quote += " Cita diferente.";changedQuote[0] = .init(text:changedQuote[0].text,evidence:quotations)
    #expect(try key != SummaryCompaction.key(sources:changedQuote,namespace:"locale/template/context-v1"))
    #expect(try key != SummaryCompaction.key(sources:changedText,namespace:"locale/template/context-v1"))
    #expect(try key != SummaryCompaction.key(sources:changedClock,namespace:"locale/template/context-v1"))
    #expect(try key != SummaryCompaction.key(sources:sources,namespace:"different-locale/template/context"))
    #expect(try key != SummaryCompaction.key(sources:Array(sources.reversed()),namespace:"locale/template/context-v1"))
}

@Test func correctingSourcesAndExplicitRebuildDiscardCompactions() async throws {
    let fixture=try await CompactionFixture();defer{fixture.clean()}
    let counter=ReductionCounter(),sources=fixture.sources
    let cache=SessionSummaryCompactionCache(store:fixture.store,session:fixture.session.id)
    _=try await SummaryCompaction.resolve(sources:sources,namespace:"pipeline",cache:cache) { await counter.generate(sources) }
    _=try await SummaryCoordinator(store:fixture.store).update(session:fixture.session,engine:QualityFixtureEngine(),final:true,rebuild:true)
    #expect(try await fixture.store.summaryCompactionCount(session:fixture.session.id)==0)
    _=try await SummaryCompaction.resolve(sources:sources,namespace:"pipeline",cache:cache) { await counter.generate(sources) }
    _=try await fixture.store.correctSegment(session:fixture.session.id,id:fixture.segments[0].id,text:"La biblioteca organiza un taller de escritura académica.")
    #expect(try await fixture.store.summaryCompactionCount(session:fixture.session.id)==0)
    let oldValues=await counter.generate(sources)
    try await cache.save(oldValues,key:SummaryCompaction.key(sources:sources,namespace:"pipeline"))
    #expect(try await fixture.store.summaryCompactionCount(session:fixture.session.id)==0)
}

@Test func compactionCacheIsBoundedAndDeletedWithItsSession() async throws {
    let fixture=try await CompactionFixture();defer{fixture.clean()}
    let counter=ReductionCounter(),sources=fixture.sources
    let cache=SessionSummaryCompactionCache(store:fixture.store,session:fixture.session.id)
    for i in 0..<17 { _=try await SummaryCompaction.resolve(sources:sources,namespace:"generation-\(i)",cache:cache) { await counter.generate(sources) } }
    #expect(try await fixture.store.summaryCompactionCount(session:fixture.session.id)==16)
    #expect(try await cache.load(key:SummaryCompaction.key(sources:sources,namespace:"generation-0"))==nil)
    let huge=TranscriptSegment(sessionID:fixture.session.id,source:.file,start:1000,end:1008,text:String(repeating:"La biblioteca prepara un catálogo digital para consultar libros. ",count:2000))
    try await fixture.store.append(huge)
    let hugeSources=[SummarySource(huge)]
    let hugeValues=await counter.generate(hugeSources)
    try await cache.save(hugeValues,key:SummaryCompaction.key(sources:hugeSources,namespace:"large"))
    #expect(try await fixture.store.summaryCompactionCount(session:fixture.session.id)==16)
    try await fixture.store.delete(session:fixture.session.id)
    #expect(try await fixture.store.summaryCompactionCount(session:fixture.session.id)==0)
}

@Test func compactionIsolationPreservesOtherSessionsAndAppendingDoesNotInvalidateEarlierGroups() async throws {
    let fixture=try await CompactionFixture();defer{fixture.clean()}
    let counter=ReductionCounter(),sources=fixture.sources
    let key=try SummaryCompaction.key(sources:sources,namespace:"pipeline")
    let cache=SessionSummaryCompactionCache(store:fixture.store,session:fixture.session.id)
    _=try await SummaryCompaction.resolve(sources:sources,namespace:"pipeline",cache:cache) { await counter.generate(sources) }
    var other=Session(title:"Otra sesión sintética",settings:AppSettings());other.status="completed"
    try await fixture.store.save(other)
    let otherCache=SessionSummaryCompactionCache(store:fixture.store,session:other.id)
    #expect(try await otherCache.load(key:key)==nil)
    let firstValues=await counter.generate(sources)
    try await otherCache.save(firstValues,key:key)
    #expect(try await fixture.store.summaryCompactionCount(session:other.id)==0)
    let segment=TranscriptSegment(sessionID:other.id,source:.file,start:0,end:8,text:"La biblioteca prepara un catálogo digital para consultar libros.")
    try await fixture.store.append(segment)
    let otherSources=[SummarySource(segment)]
    _=try await SummaryCompaction.resolve(sources:otherSources,namespace:"pipeline",cache:otherCache) { await counter.generate(otherSources) }
    try await fixture.store.append(.init(sessionID:fixture.session.id,source:.file,start:100,end:108,text:"La biblioteca describe otra etapa del catálogo digital."))
    #expect(try await cache.load(key:key) != nil)
    try await fixture.store.delete(session:fixture.session.id)
    #expect(try await fixture.store.summaryCompactionCount(session:fixture.session.id)==0)
    #expect(try await fixture.store.summaryCompactionCount(session:other.id)==1)
}

private struct PoisonedCompactionCache:SummaryCompactionCaching {
    let values:[Finding]
    func load(key:String) -> [Finding]? { values }
    func save(_ values:[Finding],key:String) {}
}
@Test func compactionRejectsUnsupportedCachedTextAndChangedEvidence() async throws {
    let fixture=try await CompactionFixture();defer{fixture.clean()}
    let counter=ReductionCounter(),sources=fixture.sources
    let original=await counter.generate(sources)
    var unsupported=original
    unsupported[0].text="El observatorio astronómico financia investigaciones sobre galaxias lejanas."
    var changedClock=original;changedClock[0].start += 1
    var missingOverview=original;missingOverview[0].kind = .decision
    for values in [unsupported,changedClock,missingOverview] {
        let result=try await SummaryCompaction.resolve(sources:sources,namespace:"pipeline",cache:PoisonedCompactionCache(values:values)) { await counter.generate(sources) }
        #expect(!result.reused)
        #expect(SummaryCompaction.valid(result.findings,sources:sources))
    }
    #expect(await counter.calls==4)
}

private actor BrokenCompactionCache:SummaryCompactionCaching {
    let cancelled:Bool
    init(cancelled:Bool=false) { self.cancelled=cancelled }
    func load(key:String) throws -> [Finding]? { if cancelled { throw CancellationError() };throw LAIError.message("Synthetic cache I/O") }
    func save(_ values:[Finding],key:String) throws { throw LAIError.message("Synthetic cache I/O") }
}
@Test func cacheFailuresDoNotDiscardValidGenerationButCancellationStillStops() async throws {
    let fixture=try await CompactionFixture();defer{fixture.clean()}
    let counter=ReductionCounter(),sources=fixture.sources
    let result=try await SummaryCompaction.resolve(sources:sources,namespace:"pipeline",cache:BrokenCompactionCache()) { await counter.generate(sources) }
    #expect(result.reused==false && result.findings.count==1)
    await #expect(throws:CancellationError.self) {
        _=try await SummaryCompaction.resolve(sources:sources,namespace:"pipeline",cache:BrokenCompactionCache(cancelled:true)) { await counter.generate(sources) }
    }
    #expect(await counter.calls==1)
}

@Test(.enabled(if:ProcessInfo.processInfo.environment["PAIMON_TEST_SUMMARY_CACHE"]=="1"),.timeLimit(.minutes(3)))
func nativeHierarchicalCompactionReusesValidatedReductionsAcrossEngineInstances() async throws {
    let fixture=try await CompactionFixture(count:12);defer{fixture.clean()}
    let previous=fixture.segments.map { Finding(kind:.overview,text:$0.text,segmentID:$0.id,quote:$0.text,start:$0.start,end:$0.end) }
    let first=FoundationSummaryEngine(compactionCache:SessionSummaryCompactionCache(store:fixture.store,session:fixture.session.id))
    let started=ProcessInfo.processInfo.systemUptime
    let a=try await first.summarize(segments:[],previous:previous,final:true,locale:"es-ES")
    let firstSeconds=ProcessInfo.processInfo.systemUptime-started
    let firstUsage=await first.usage();await first.unload()
    let reopened=try SessionStore(directory:fixture.directory)
    let second=FoundationSummaryEngine(compactionCache:SessionSummaryCompactionCache(store:reopened,session:fixture.session.id))
    let retryStart=ProcessInfo.processInfo.systemUptime
    let b=try await second.summarize(segments:[],previous:previous,final:true,locale:"es-ES")
    let retrySeconds=ProcessInfo.processInfo.systemUptime-retryStart
    let retryUsage=await second.usage()
    #expect(a==b)
    #expect(firstUsage.generationRequests>=3)
    #expect(retryUsage.generationRequests==0)
    #expect(retryUsage.compactionCacheHits>=3)
    #expect(b.contains{$0.kind == .overview})
    await second.unload()
    if let path=ProcessInfo.processInfo.environment["PAIMON_COMPACTION_REPORT"] {
        let report:[String:Any]=["synthetic":true,"sources":12,"firstRequests":firstUsage.generationRequests,"retryRequests":retryUsage.generationRequests,"reused":retryUsage.compactionCacheHits,"firstSeconds":firstSeconds,"retrySeconds":retrySeconds,"identicalFindings":a==b,"clientFootprintMB":ResourceMetrics.current().footprintMB,"note":"Client footprint excludes Apple model services. Not a general memory or latency benchmark."]
        try JSONSerialization.data(withJSONObject:report,options:[.prettyPrinted,.sortedKeys]).write(to:URL(fileURLWithPath:path),options:.atomic)
    }
}
