import CSQLite
import Foundation
import Testing
@testable import LAICore

@Test(arguments:[0,1,3,4,5,6,7,120])
func finalContextOnlyReadsFirstAndLastFindingsPerCategory(_ count:Int) async throws {
    let directory=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at:directory) }
    let store=try SessionStore(directory:directory)
    let session=Session(title:"Contexto sintético",settings:AppSettings())
    try await store.save(session)
    let kinds:[FindingKind]=[.decision,.task,.question,.concept]
    var groups:[[Finding]]=[]
    for kind in kinds {
        var values:[Finding]=[]
        for index in 0..<count {
            let start=Double(index/2)
            let value=Finding(kind:kind,text:"Registro \(kind.rawValue) \(index)",segmentID:"\(kind.rawValue)-\(index)",quote:"Evidencia",start:start,end:start+1)
            values.append(value)
        }
        groups.append(values)
    }
    try await store.save(SummarySnapshot(sessionID:session.id,throughRow:0,isFinal:true,findings:groups.flatMap{$0}))
    var expectedByKind:[[Finding]]=[]
    for kind in kinds {
        let ordered=try await store.findings(session:session.id,template:.meeting,kind:kind,limit:200)
        expectedByKind.append(count<=6 ? ordered:Array(ordered.prefix(3))+Array(ordered.suffix(3)))
    }
    // An unselected middle row must not be decoded. This also catches regressions
    // that walk the whole register before retaining only its six extreme rows.
    if count==120 {
        var db:OpaquePointer?
        #expect(sqlite3_open(directory.appendingPathComponent("sessions.sqlite").path,&db)==SQLITE_OK)
        defer { sqlite3_close(db) }
        #expect(sqlite3_exec(db,"UPDATE findings SET data='not JSON' WHERE start=25",nil,nil,nil)==SQLITE_OK)
    }
    let context=try await store.finalContext(session:session.id,template:.meeting)
    #expect(context.count<=24)
    for (kind,expected) in zip(kinds,expectedByKind) {
        #expect(context.filter{$0.kind==kind}==expected)
    }
    let other=Session(title:"Otra sesión",settings:AppSettings())
    try await store.save(other)
    #expect(try await store.finalContext(session:other.id,template:.meeting).isEmpty)
    let otherTemplate=try #require(SummaryTemplate.allCases.first{$0 != .meeting})
    #expect(try await store.finalContext(session:session.id,template:otherTemplate).isEmpty)
}
