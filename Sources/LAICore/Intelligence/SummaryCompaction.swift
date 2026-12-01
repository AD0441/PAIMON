import Foundation

/// A small, session-scoped store of already validated reductions, not model weights.
public protocol SummaryCompactionCaching:Sendable {
    func load(key:String) async throws -> [Finding]?
    func save(_ values:[Finding],key:String) async throws
}

public struct SessionSummaryCompactionCache:SummaryCompactionCaching {
    private let store:SessionStore
    private let session:UUID
    public init(store:SessionStore,session:UUID) { self.store=store;self.session=session }
    public func load(key:String) async throws -> [Finding]? { try await store.cachedSummaryCompaction(session:session,key:key) }
    public func save(_ values:[Finding],key:String) async throws { try await store.saveSummaryCompaction(values,session:session,key:key) }
}

struct SummaryCompaction {
    struct Result:Sendable { let findings:[Finding];let reused:Bool }
    private struct Input:Encodable {
        let namespace:String
        let sources:[Source]
        struct Source:Encodable { let text:String;let evidence:[FindingEvidence] }
    }
    static func key(sources:[SummarySource],namespace:String) throws -> String {
        let encoder=JSONEncoder();encoder.outputFormatting=[.sortedKeys]
        let input=Input(namespace:namespace,sources:sources.map{.init(text:$0.text,evidence:$0.evidence)})
        return TranscriptReviewer.fingerprint([String(decoding:try encoder.encode(input),as:UTF8.self)])
    }
    static func valid(_ values:[Finding],sources:[SummarySource]) -> Bool {
        guard (1...2).contains(values.count),values.filter({$0.kind == .overview}).count==1 else { return false }
        let allowed=Set(sources.flatMap(\.evidence))
        let material=sources.map(\.text).joined(separator:"\n")
        return values.allSatisfy { value in
            (value.kind == .overview || value.kind == .topic) &&
                value.text.count >= (value.kind == .overview ? 35:1) && value.text.count <= (value.kind == .overview ? 650:1200) &&
                value.owner==nil && value.due==nil && !value.evidence.isEmpty &&
                value.evidence.allSatisfy(allowed.contains) && SummaryGrounding.supports(value.text,source:material)
        }
    }
    static func resolve(sources:[SummarySource],namespace:String,cache:(any SummaryCompactionCaching)?,
                        generate:@Sendable () async throws -> [Finding]) async throws -> Result {
        try Task.checkCancellation()
        guard !sources.isEmpty else { throw SummaryResponseError.insufficient }
        // Without a cache there is no need to hash/copy the evidence payload.
        guard let cache else { return .init(findings:try await generate(),reused:false) }
        let key=try key(sources:sources,namespace:namespace)
        let previous:[Finding]?
        do { previous=try await cache.load(key:key) }
        catch is CancellationError { throw CancellationError() }
        catch { previous=nil }
        try Task.checkCancellation()
        if let previous,valid(previous,sources:sources) { return .init(findings:previous,reused:true) }
        let values=try await generate()
        try Task.checkCancellation()
        if valid(values,sources:sources) {
            do { try await cache.save(values,key:key) }
            catch is CancellationError { throw CancellationError() }
            catch { /* A cache write must not discard a valid generated summary. */ }
        }
        try Task.checkCancellation()
        return .init(findings:values,reused:false)
    }
}

public struct FoundationSummaryUsage:Codable,Sendable {
    public let generationRequests:Int
    public let compactionCacheHits:Int
}
