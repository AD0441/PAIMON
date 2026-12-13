import CSQLite
import Foundation
import Testing
@testable import LAICore

@Test func finalSummaryQueueKeepsItsOrderAcrossFailuresCompletionsAndNewJobs() async throws {
    let directory=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at:directory) }
    let store=try SessionStore(directory:directory)
    var records:[Session]=[]
    for index in 0..<11 {
        let session=Session(title:"Trabajo \(index)",settings:AppSettings())
        try await store.save(session);try await store.requestFinalSummary(session:session.id)
        records.append(session)
    }
    var db:OpaquePointer?
    #expect(sqlite3_open(directory.appendingPathComponent("sessions.sqlite").path,&db)==SQLITE_OK)
    #expect(sqlite3_exec(db,"UPDATE summary_final_jobs SET created=1",nil,nil,nil)==SQLITE_OK)
    sqlite3_close(db)
    let watermark=try #require(try await store.pendingFinalSummaryWatermark())
    let new=Session(title:"Encolado después del watermark",settings:AppSettings())
    try await store.save(new);try await store.requestFinalSummary(session:new.id)
    var visited:[UUID]=[],cursor:SummaryJobCursor?
    while true {
        let page=try await store.pendingFinalJobs(after:cursor,through:watermark,limit:3)
        if page.isEmpty { break }
        for job in page {
            visited.append(job.session.id)
            // Retain one failed job while deleting successful earlier entries.
            if visited.count != 1 { try await store.completeFinalSummary(session:job.session.id) }
            cursor=job.cursor
        }
    }
    #expect(visited==records.map(\.id).sorted{$0.uuidString<$1.uuidString})
    #expect(try await store.pendingFinalJobs(after:watermark).map(\.session.id)==[new.id])
    #expect(try await store.pendingFinalJobs(through:watermark).map(\.session.id)==Array(visited.prefix(1)))
    #expect(try await store.pendingFinalJobs(limit:0).count==1)
}
