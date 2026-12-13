import Foundation
import Testing
@testable import LAICore

@Test func discourseBatchRollsBackReplacementAndCursorAfterALaterInvalidCitation() async throws {
    let directory=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at:directory) }
    let store=try SessionStore(directory:directory)
    var session=Session(title:"Transacción sintética",settings:AppSettings());session.status="completed"
    try await store.save(session)
    let segment=TranscriptSegment(sessionID:session.id,source:.file,start:0,end:8,text:"Propongo revisar el catálogo de la biblioteca.")
    try await store.append(segment)
    let evidence=FindingEvidence(segmentID:segment.id,quote:segment.text,start:0,end:8)
    func item(_ id:String,_ quote:FindingEvidence) -> DiscourseFinding {
        .init(id:id,kind:.proposal,text:"Revisar el catálogo",topic:"Biblioteca",parentTopic:"",evidence:[quote],target:nil,relation:.none)
    }
    let original=item("original",evidence)
    let replacement=item("nuevo",evidence)
    let invalid=item("sin-respaldo",.init(segmentID:segment.id,quote:"Esta cita no aparece.",start:0,end:8))
    try await store.commitDiscourse([original],session:session,stamp:"anterior",revision:0,through:0,final:false,rejected:0)
    let cursor=try await store.lastTranscriptRow(session:session.id)
    await #expect(throws:LAIError.self) {
        try await store.commitDiscourse([replacement,invalid],session:session,stamp:"actual",revision:0,through:cursor,final:true,rejected:0)
    }
    #expect(try await store.discourseFindings(session:session.id).map(\.id)==[original.id])
    #expect(try await store.discourseState(session:session.id)?.stamp=="anterior")
    #expect(try await store.discourseState(session:session.id)?.through==0)
    try await store.commitDiscourse([replacement],session:session,stamp:"actual",revision:0,through:cursor,final:true,rejected:0)
    #expect(try await store.discourseFindings(session:session.id).map(\.id)==[replacement.id])
    #expect(try await store.discourseState(session:session.id)?.final==true)
}
