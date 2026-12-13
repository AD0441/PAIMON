import CSQLite
import Foundation
import Testing
@testable import LAICore

@Test(.timeLimit(.minutes(1)))
func sessionDeletionPreservesAudioAndSessionWhenSQLiteCannotAcquireItsWriteLock() async throws {
    let directory=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at:directory) }
    let store=try SessionStore(directory:directory)
    let session=Session(title:"Borrado sintético",settings:AppSettings())
    try await store.save(session)
    let folder=directory.appendingPathComponent(session.id.uuidString)
    try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
    let audio=folder.appendingPathComponent("system.caf")
    let contents=Data([1,2,3,4]);try contents.write(to:audio)
    var lock:OpaquePointer?
    #expect(sqlite3_open(directory.appendingPathComponent("sessions.sqlite").path,&lock)==SQLITE_OK)
    defer { sqlite3_close(lock) }
    #expect(sqlite3_exec(lock,"BEGIN IMMEDIATE",nil,nil,nil)==SQLITE_OK)
    await #expect(throws:LAIError.self) { try await store.delete(session:session.id) }
    #expect(sqlite3_exec(lock,"ROLLBACK",nil,nil,nil)==SQLITE_OK)
    #expect(try await store.session(id:session.id) != nil)
    #expect(FileManager.default.fileExists(atPath:audio.path))
    if FileManager.default.fileExists(atPath:audio.path) { #expect(try Data(contentsOf:audio)==contents) }
}

private struct DeletionFixture {
    let directory:URL
    let store:SessionStore
    let session:Session
    let bytes=Data([9,8,7,6])
    var folder:URL { directory.appendingPathComponent(session.id.uuidString) }
    var retired:URL { directory.appendingPathComponent(".deleting-"+session.id.uuidString) }
    init() async throws {
        directory=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        store=try SessionStore(directory:directory)
        var record=Session(title:"Recuperación de borrado sintético",settings:AppSettings());record.status="completed";session=record
        try await store.save(session)
        try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
        try bytes.write(to:folder.appendingPathComponent("system.caf"))
    }
    func clean() { try? FileManager.default.removeItem(at:directory) }
    func database(_ operation:(OpaquePointer) throws -> Void) throws {
        var connection:OpaquePointer?
        guard sqlite3_open(directory.appendingPathComponent("sessions.sqlite").path,&connection)==SQLITE_OK,let connection else {
            throw LAIError.message("No se pudo abrir el fixture SQLite")
        }
        defer { sqlite3_close(connection) }
        try SQLite.write(in:connection,"PRAGMA foreign_keys=ON")
        try operation(connection)
    }
    func intent(in db:OpaquePointer) throws {
        try SQLite.write(in:db,"INSERT INTO session_deletion_journal(session) VALUES(?)",[session.id.uuidString])
    }
}

@Test(arguments:[false,true])
func interruptedDeletionRestoresLiveSessionAudioBeforeReturningTheStore(_ staged:Bool) async throws {
    let fixture=try await DeletionFixture();defer{fixture.clean()}
    try fixture.database { try fixture.intent(in:$0) }
    if staged { try FileManager.default.moveItem(at:fixture.folder,to:fixture.retired) }
    let reopened=try SessionStore(directory:fixture.directory)
    #expect(try await reopened.session(id:fixture.session.id) != nil)
    #expect(try Data(contentsOf:fixture.folder.appendingPathComponent("system.caf"))==fixture.bytes)
    #expect(!FileManager.default.fileExists(atPath:fixture.retired.path))
    #expect(try await reopened.pendingSessionDeletionCount()==0)
}

@Test func interruptedCommittedDeletionPurgesAudioAndIntentOnReopen() async throws {
    let fixture=try await DeletionFixture();defer{fixture.clean()}
    try fixture.database { db in
        try fixture.intent(in:db)
        try SQLite.write(in:db,"DELETE FROM sessions WHERE id=?",[fixture.session.id.uuidString])
    }
    try FileManager.default.moveItem(at:fixture.folder,to:fixture.retired)
    let reopened=try SessionStore(directory:fixture.directory)
    #expect(try await reopened.session(id:fixture.session.id)==nil)
    #expect(!FileManager.default.fileExists(atPath:fixture.folder.path))
    #expect(!FileManager.default.fileExists(atPath:fixture.retired.path))
    #expect(try await reopened.pendingSessionDeletionCount()==0)
}

@Test func failedDeletionCommitRestoresTheRenamedAudioAndOriginalRecord() async throws {
    let fixture=try await DeletionFixture();defer{fixture.clean()}
    try fixture.database { db in
        let commits=UnsafeMutablePointer<Int>.allocate(capacity:1)
        commits.initialize(to:0)
        defer { sqlite3_commit_hook(db,nil,nil);commits.deinitialize(count:1);commits.deallocate() }
        sqlite3_commit_hook(db,{ context in
            guard let context else { return 0 }
            let calls=context.assumingMemoryBound(to:Int.self)
            calls.pointee += 1
            return calls.pointee==2 ? 1:0
        },commits)
        #expect(throws:LAIError.self) { try SessionDeletionJournal(db:db,directory:fixture.directory).delete(session:fixture.session.id) }
        #expect(commits.pointee>=2)
    }
    #expect(try await fixture.store.session(id:fixture.session.id) != nil)
    #expect(try Data(contentsOf:fixture.folder.appendingPathComponent("system.caf"))==fixture.bytes)
    #expect(!FileManager.default.fileExists(atPath:fixture.retired.path))
    #expect(try await fixture.store.pendingSessionDeletionCount()==0)
}

@Test func ambiguousDeletionAudioDoesNotBlockOtherSessionHistoryOrOverwriteEitherCopy() async throws {
    let fixture=try await DeletionFixture();defer{fixture.clean()}
    let other=Session(title:"Historial independiente",settings:AppSettings())
    try await fixture.store.save(other)
    try fixture.database { try fixture.intent(in:$0) }
    try FileManager.default.createDirectory(at:fixture.retired,withIntermediateDirectories:true)
    let second=Data([1,1,1]);try second.write(to:fixture.retired.appendingPathComponent("system.caf"))
    let reopened=try SessionStore(directory:fixture.directory)
    #expect(try await reopened.sessions().count==2)
    #expect(try Data(contentsOf:fixture.folder.appendingPathComponent("system.caf"))==fixture.bytes)
    #expect(try Data(contentsOf:fixture.retired.appendingPathComponent("system.caf"))==second)
    #expect(try await reopened.pendingSessionDeletionCount()==1)
}

@Test(arguments:[false,true])
func sessionDeletionRemovesSymbolicLinksWithoutFollowingTheirTargets(_ dangling:Bool) async throws {
    let fixture=try await DeletionFixture();defer{fixture.clean()}
    let outside=FileManager.default.temporaryDirectory.appendingPathComponent("paimon-unowned-\(UUID())")
    defer { try? FileManager.default.removeItem(at:outside) }
    if !dangling {
        try FileManager.default.createDirectory(at:outside,withIntermediateDirectories:true)
        try fixture.bytes.write(to:outside.appendingPathComponent("original.caf"))
    }
    try FileManager.default.removeItem(at:fixture.folder)
    try FileManager.default.createSymbolicLink(at:fixture.folder,withDestinationURL:outside)
    #expect(try await fixture.store.delete(session:fixture.session.id) == .complete)
    #expect((try? FileManager.default.destinationOfSymbolicLink(atPath:fixture.folder.path))==nil)
    if !dangling { #expect(try Data(contentsOf:outside.appendingPathComponent("original.caf"))==fixture.bytes) }
    #expect(try await fixture.store.pendingSessionDeletionCount()==0)
}

@Test(.timeLimit(.minutes(1))) func malformedDeletionIdentifiersCannotEscapeStorageOrStallRecovery() async throws {
    let fixture=try await DeletionFixture();defer{fixture.clean()}
    try fixture.database { db in
        for invalid in ["../../external",fixture.session.id.uuidString+"\0invalid"] {
            // Explicit byte length preserves NUL for the corrupted-row fixture.
            var statement:OpaquePointer?
            #expect(sqlite3_prepare_v2(db,"INSERT INTO session_deletion_journal(session) VALUES(?)",-1,&statement,nil)==SQLITE_OK)
            defer { sqlite3_finalize(statement) }
            invalid.withCString { pointer in
                _=sqlite3_bind_text(statement,1,pointer,Int32(invalid.utf8.count),unsafeBitCast(-1,to:sqlite3_destructor_type.self))
            }
            #expect(sqlite3_step(statement)==SQLITE_DONE)
        }
    }
    let reopened=try SessionStore(directory:fixture.directory)
    #expect(try await reopened.pendingSessionDeletionCount()==2)
    #expect(try Data(contentsOf:fixture.folder.appendingPathComponent("system.caf"))==fixture.bytes)
    #expect(try await reopened.session(id:fixture.session.id) != nil)
}

@Test func rejectedStoreInitializationReleasesTheConnectionAndAllowsSchemaRepair() async throws {
    let directory=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
    defer { try? FileManager.default.removeItem(at:directory) }
    var db:OpaquePointer?
    #expect(sqlite3_open(directory.appendingPathComponent("sessions.sqlite").path,&db)==SQLITE_OK)
    #expect(sqlite3_exec(db,"CREATE TABLE summaries(invalid TEXT)",nil,nil,nil)==SQLITE_OK)
    sqlite3_close(db)
    #expect(throws:LAIError.self) { try SessionStore(directory:directory) }
    #expect(sqlite3_open(directory.appendingPathComponent("sessions.sqlite").path,&db)==SQLITE_OK)
    #expect(sqlite3_exec(db,"DROP TABLE summaries",nil,nil,nil)==SQLITE_OK)
    sqlite3_close(db)
    let repaired=try SessionStore(directory:directory)
    #expect(try await repaired.sessions().isEmpty)
}

@Test(.timeLimit(.minutes(1)))
func deletionRecoverySweepDoesNotWaitPerIntentBehindAPinnedWALReader() async throws {
    let fixture=try await DeletionFixture();defer{fixture.clean()}
    var ids=[fixture.session.id]
    for index in 0..<4 {
        let session=Session(title:"Borrado pendiente \(index)",settings:AppSettings())
        try await fixture.store.save(session);ids.append(session.id)
        let folder=fixture.directory.appendingPathComponent(session.id.uuidString)
        try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
        try fixture.bytes.write(to:folder.appendingPathComponent("system.caf"))
    }
    var reader:OpaquePointer?
    #expect(sqlite3_open(fixture.directory.appendingPathComponent("sessions.sqlite").path,&reader)==SQLITE_OK)
    defer { sqlite3_exec(reader,"ROLLBACK",nil,nil,nil);sqlite3_close(reader) }
    #expect(sqlite3_exec(reader,"BEGIN; SELECT data FROM sessions",nil,nil,nil)==SQLITE_OK)
    try fixture.database { db in
        for id in ids {
            try SQLite.write(in:db,"INSERT INTO session_deletion_journal(session) VALUES(?)",[id.uuidString])
            try SQLite.write(in:db,"DELETE FROM sessions WHERE id=?",[id.uuidString])
        }
    }
    for id in ids {
        try FileManager.default.moveItem(at:fixture.directory.appendingPathComponent(id.uuidString),to:fixture.directory.appendingPathComponent(".deleting-"+id.uuidString))
    }
    let started=ContinuousClock.now
    let reopened=try SessionStore(directory:fixture.directory)
    #expect(started.duration(to:ContinuousClock.now) < .seconds(2))
    #expect(try await reopened.sessions().isEmpty)
    #expect(try await reopened.pendingSessionDeletionCount()==5)
    for id in ids { #expect(!FileManager.default.fileExists(atPath:fixture.directory.appendingPathComponent(".deleting-"+id.uuidString).path)) }
    // A failed sweep restores the connection's own contention policy too.
    try fixture.database { db in
        #expect(sqlite3_busy_timeout(db,117)==SQLITE_OK)
        #expect(throws:LAIError.self) { try SessionDeletionJournal(db:db,directory:fixture.directory).recoverPending() }
        let row=try SQLite.statement(in:db,"PRAGMA busy_timeout");defer{sqlite3_finalize(row)}
        #expect(sqlite3_step(row)==SQLITE_ROW)
        #expect(sqlite3_column_int(row,0)==117)
    }
    #expect(sqlite3_exec(reader,"ROLLBACK",nil,nil,nil)==SQLITE_OK)
    let finished=try SessionStore(directory:fixture.directory)
    #expect(try await finished.pendingSessionDeletionCount()==0)
}

private final class DeletionCheckpointRace {
    let other:OpaquePointer
    let session:UUID
    var armed=false
    var fired=false
    var failed=false
    init(other:OpaquePointer,session:UUID) { self.other=other;self.session=session }
}

@Test func deletionCheckpointRetainsIntentsThatBecomePurgedAfterItsSnapshot() async throws {
    let fixture=try await DeletionFixture();defer{fixture.clean()}
    let later=Session(title:"Otra eliminación concurrente",settings:AppSettings())
    try await fixture.store.save(later)
    try fixture.database { main in
        try fixture.database { other in
            try SQLite.write(in:other,"INSERT INTO session_deletion_journal(session) VALUES(?)",[later.id.uuidString])
            let state=DeletionCheckpointRace(other:other,session:later.id)
            let context=Unmanaged.passRetained(state)
            defer { sqlite3_trace_v2(main,0,nil,nil);context.release() }
            sqlite3_trace_v2(main,UInt32(SQLITE_TRACE_STMT),{ _,context,statement,_ in
                guard let context,let statement,let sql=sqlite3_sql(OpaquePointer(statement)) else { return 0 }
                let state=Unmanaged<DeletionCheckpointRace>.fromOpaque(context).takeUnretainedValue()
                let text=String(cString:sql)
                if text.hasPrefix("INSERT INTO deletion_cleanup_batch SELECT") { state.armed=true }
                else if state.armed,!state.fired,text=="BEGIN IMMEDIATE" {
                    // This trace runs before the first connection acquires its
                    // post-checkpoint write lock. Only the second connection writes.
                    state.fired=true
                    do {
                        try SQLite.transaction(in:state.other) {
                            try SQLite.write(in:state.other,"DELETE FROM sessions WHERE id=?",[state.session.uuidString])
                            try SQLite.write(in:state.other,"UPDATE session_deletion_journal SET purged=1 WHERE session=?",[state.session.uuidString])
                        }
                    } catch { state.failed=true }
                }
                return 0
            },context.toOpaque())
            #expect(try SessionDeletionJournal(db:main,directory:fixture.directory).delete(session:fixture.session.id) == .complete)
            #expect(state.fired && !state.failed)
        }
    }
    #expect(try await fixture.store.pendingSessionDeletionCount()==1)
    #expect(try await fixture.store.session(id:later.id)==nil)
    let finished=try SessionStore(directory:fixture.directory)
    #expect(try await finished.pendingSessionDeletionCount()==0)
}

@Test func startupDeletionRecoveryDoesNotWaitPerIntentForAnotherWriter() async throws {
    let fixture=try await DeletionFixture();defer{fixture.clean()}
    try fixture.database { try fixture.intent(in:$0) }
    try FileManager.default.moveItem(at:fixture.folder,to:fixture.retired)
    try fixture.database { writer in
        try SQLite.write(in:writer,"BEGIN IMMEDIATE")
        defer { try? SQLite.write(in:writer,"ROLLBACK") }
        try fixture.database { recovery in
            #expect(sqlite3_busy_timeout(recovery,3000)==SQLITE_OK)
            let started=ContinuousClock.now
            try SessionDeletionJournal(db:recovery,directory:fixture.directory).recoverPending()
            #expect(started.duration(to:ContinuousClock.now) < .seconds(2))
        }
    }
    #expect(try await fixture.store.pendingSessionDeletionCount()==1)
    let reopened=try SessionStore(directory:fixture.directory)
    #expect(try Data(contentsOf:fixture.folder.appendingPathComponent("system.caf"))==fixture.bytes)
    #expect(try await reopened.pendingSessionDeletionCount()==0)
}
