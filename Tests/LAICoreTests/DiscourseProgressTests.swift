import Foundation
import Testing
@testable import LAICore

@Test func discourseProgressUsesCheckpointCountsAndInvalidatesAfterCorrections() async throws {
    let directory=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString);defer{try? FileManager.default.removeItem(at:directory)}
    let store=try SessionStore(directory:directory)
    var session=Session(title:"Avance sintético",settings:AppSettings());session.status="completed";try await store.save(session)
    var segments:[TranscriptSegment]=[]
    for i in 0..<5 {
        let value=TranscriptSegment(sessionID:session.id,source:.file,start:Double(i*10),end:Double(i*10+8),text:"Propongo revisar el catálogo de biblioteca en la etapa \(i).")
        segments.append(value);try await store.append(value)
    }
    let rows=try await store.segments(session:session.id)
    let stamp=DiscourseAnalyzer.stamp(session:session,revision:0)
    let blank=try await store.discourseProgress(session:session.id)
    #expect(blank.processed==0 && blank.total==5 && blank.canResume==false)
    try await store.commitDiscourse([],session:session,stamp:stamp,revision:0,through:rows[1].0,final:false,rejected:0)
    let partial=try await store.discourseProgress(session:session.id)
    #expect(partial.processed==2 && partial.pending==3 && partial.canResume)
    #expect(partial.fraction==0.4 && partial.isFinal==false)
    try await store.commitDiscourse([],session:session,stamp:stamp,revision:0,through:rows[4].0,final:true,rejected:0)
    let final=try await store.discourseProgress(session:session.id)
    #expect(final.fraction==1 && final.isFinal && final.canResume==false)
    _=try await store.correctSegment(session:session.id,id:segments[0].id,text:"Propongo organizar un taller de escritura.")
    let stale=try await store.discourseProgress(session:session.id)
    #expect(stale.needsRefresh && stale.processed==0 && stale.pending==5 && stale.isFinal==false && stale.canResume==false)
    try await store.delete(session:session.id)
    let deleted=try await store.discourseProgress(session:session.id)
    #expect(deleted.total==0 && deleted.state==nil && deleted.fraction==0)
}
