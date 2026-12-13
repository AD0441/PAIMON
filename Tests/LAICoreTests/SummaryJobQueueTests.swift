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

@Test func finalSummaryQueueRejectsCorruptedSessionIdentityInsteadOfRepeatingACursor() async throws {
    let directory=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at:directory) }
    let store=try SessionStore(directory:directory)
    let record=Session(title:"Identidad sintética",settings:AppSettings())
    try await store.save(record);try await store.requestFinalSummary(session:record.id)
    var altered=record;altered.id=UUID()
    var db:OpaquePointer?
    #expect(sqlite3_open(directory.appendingPathComponent("sessions.sqlite").path,&db)==SQLITE_OK)
    let connection=try #require(db);defer{sqlite3_close(connection)}
    let text=String(decoding:try JSONEncoder().encode(altered),as:UTF8.self)
    try SQLite.write(in:connection,"UPDATE sessions SET data=? WHERE id=?",[text,record.id.uuidString])
    await #expect(throws:LAIError.self) { try await store.pendingFinalJobs() }
}

private enum QueueCoordinateCorruption:CaseIterable { case timestamp,lowercase,nul,infinity }

@Test(arguments:QueueCoordinateCorruption.allCases)
private func finalSummaryWatermarkRejectsCoordinatesThatCannotPreserveSQLiteOrdering(_ corruption:QueueCoordinateCorruption) async throws {
    let directory=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at:directory) }
    let store=try SessionStore(directory:directory)
    var record=Session(title:"Coordenada sintética",settings:AppSettings())
    record.id=try #require(UUID(uuidString:"AAAAAAAA-BBBB-4CCC-8DDD-EEEEEEEEEEEE"))
    try await store.save(record);try await store.requestFinalSummary(session:record.id)
    var db:OpaquePointer?
    #expect(sqlite3_open(directory.appendingPathComponent("sessions.sqlite").path,&db)==SQLITE_OK)
    let connection=try #require(db);defer{sqlite3_close(connection)}
    let sql:String
    switch corruption {
    case .timestamp:sql="UPDATE summary_final_jobs SET created='not numeric'"
    case .lowercase:sql="UPDATE summary_final_jobs SET session=lower(session)"
    case .nul:sql="UPDATE summary_final_jobs SET session=session||char(0)||'suffix'"
    case .infinity:sql="UPDATE summary_final_jobs SET created=1e999"
    }
    try SQLite.write(in:connection,sql)
    await #expect(throws:LAIError.self) { try await store.pendingFinalSummaryWatermark() }
}
