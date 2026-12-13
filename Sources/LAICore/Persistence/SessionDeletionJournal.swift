import CSQLite
import Darwin
import Foundation

public enum SessionDeletionResult:Sendable,Equatable {
    case complete
    case cleanupPending(String)
}

/// A durable intent bridges SQLite and same-volume filesystem renames. This value
/// never leaves the actor/initializer that exclusively owns its connection.
struct SessionDeletionJournal {
    private enum Conflict:Error { case missingIntent }
    private enum Recovery:Equatable { case restored,removed }
    let db:OpaquePointer
    let directory:URL

    func delete(session:UUID) throws -> SessionDeletionResult {
        for _ in 0..<3 {
            // The intent must be committed before moving any audio.
            try SQLite.write(in:db,"INSERT OR IGNORE INTO session_deletion_journal(session) VALUES(?)",[session.uuidString])
            do {
                try SQLite.transaction(in:db) {
                    // Another opening may have recovered the intent between locks.
                    guard try contains(session) else { throw Conflict.missingIntent }
                    try SQLite.write(in:db,"DELETE FROM sessions WHERE id=?",[session.uuidString])
                    try quarantineAudio(session)
                }
            } catch Conflict.missingIntent { continue }
            catch {
                let originalError=error
                guard sqlite3_get_autocommit(db) != 0 else { throw originalError }
                if let recovered=try? recover(session),recovered == .removed { return .complete }
                throw originalError
            }
            let outcome:Recovery
            do { outcome=try recover(session) }
            catch {
                if (try? exists("SELECT 1 FROM sessions WHERE id=?",values:[session.uuidString]))==true { throw error }
                return .cleanupPending(error.localizedDescription)
            }
            guard outcome == .removed else { throw LAIError.message("La sesión se restauró desde otra instancia. No se retiró su audio.") }
            return .complete
        }
        throw LAIError.message("Otra instancia cambió la sesión durante el borrado. Vuelve a intentarlo.")
    }

    /// Restore/purge each directory independently, then attempt privacy maintenance
    /// once for the sweep. A pinned WAL reader cannot add a timeout per intent.
    func recoverPending() throws {
        // Opening a second connection must not wait once per intent behind a
        // writer or pinned reader. Retain unfinished work and retry on next open.
        let timeout=try configuredBusyTimeout()
        sqlite3_busy_timeout(db,0)
        defer { sqlite3_busy_timeout(db,timeout) }
        let watermark=try lastSequence()
        var cursor:Int64=0
        while true {
            let page=try pendingIDs(after:cursor,through:watermark)
            guard let last=page.last else { break }
            for (_,value) in page {
                guard let id=UUID(uuidString:value),id.uuidString==value else { continue }
                do { _=try applyRecovery(id) }
                catch {
                    // File errors retain this intent; a broken transaction cannot
                    // safely be reused for any other session.
                    guard sqlite3_get_autocommit(db) != 0 else { throw error }
                }
            }
            cursor=last.0
        }
        try finishPurges()
    }

    private func configuredBusyTimeout() throws -> Int32 {
        let row=try SQLite.statement(in:db,"PRAGMA busy_timeout")
        defer { sqlite3_finalize(row) }
        guard sqlite3_step(row)==SQLITE_ROW else { throw SQLite.failure(in:db) }
        return sqlite3_column_int(row,0)
    }

    private func lastSequence() throws -> Int64 {
        let row=try SQLite.statement(in:db,"SELECT COALESCE(MAX(seq),0) FROM session_deletion_journal")
        defer { sqlite3_finalize(row) }
        guard sqlite3_step(row)==SQLITE_ROW else { throw SQLite.failure(in:db) }
        return sqlite3_column_int64(row,0)
    }

    func pendingCount() throws -> Int {
        let row=try SQLite.statement(in:db,"SELECT count(*) FROM session_deletion_journal")
        defer { sqlite3_finalize(row) }
        guard sqlite3_step(row)==SQLITE_ROW else { throw SQLite.failure(in:db) }
        return Int(sqlite3_column_int64(row,0))
    }

    private func pendingIDs(after cursor:Int64,through watermark:Int64) throws -> [(Int64,String)] {
        let rows=try SQLite.statement(in:db,"SELECT seq,session FROM session_deletion_journal WHERE seq>? AND seq<=? ORDER BY seq LIMIT 50",values:[String(cursor),String(watermark)])
        defer { sqlite3_finalize(rows) }
        var values:[(Int64,String)]=[]
        var status=sqlite3_step(rows)
        while status==SQLITE_ROW {
            if let value=sqlite3_column_text(rows,1) {
                let count=Int(sqlite3_column_bytes(rows,1))
                let raw=String(decoding:UnsafeBufferPointer(start:value,count:count),as:UTF8.self)
                values.append((sqlite3_column_int64(rows,0),raw))
            }
            status=sqlite3_step(rows)
        }
        guard status==SQLITE_DONE else { throw SQLite.failure(in:db) }
        return values
    }

    private func contains(_ session:UUID) throws -> Bool {
        try exists("SELECT 1 FROM session_deletion_journal WHERE session=?",values:[session.uuidString])
    }
    private func exists(_ sql:String,values:[String]=[]) throws -> Bool {
        let row=try SQLite.statement(in:db,sql,values:values)
        defer { sqlite3_finalize(row) }
        switch sqlite3_step(row) {
        case SQLITE_ROW:return true
        case SQLITE_DONE:return false
        default:throw SQLite.failure(in:db)
        }
    }

    private func recover(_ session:UUID) throws -> Recovery {
        let outcome=try applyRecovery(session)
        if outcome == .removed { try finishPurges() }
        return outcome
    }

    private func applyRecovery(_ session:UUID) throws -> Recovery {
        try SQLite.transaction(in:db) {
            let alive=try exists("SELECT 1 FROM sessions WHERE id=?",values:[session.uuidString])
            guard try contains(session) else { return alive ? Recovery.restored:.removed }
            if alive {
                try restoreAudio(session)
                try clearIntent(session)
                return Recovery.restored
            }
            for url in [audio(session),quarantine(session)] where try pathExists(url) {
                try FileManager.default.removeItem(at:url)
            }
            try SQLite.write(in:db,"UPDATE session_deletion_journal SET purged=1 WHERE session=?",[session.uuidString])
            return Recovery.removed
        }
    }

    private func finishPurges() throws {
        guard try exists("SELECT 1 FROM session_deletion_journal WHERE purged=1 LIMIT 1") else { return }
        // Capture exact eligible sequences before checkpointing. A concurrent
        // deletion must keep its intent if it reaches purged=1 after this snapshot.
        // TEMP stores only integer IDs and is discarded with the connection.
        try SQLite.write(in:db,"CREATE TEMP TABLE IF NOT EXISTS deletion_cleanup_batch(seq INTEGER PRIMARY KEY)")
        try SQLite.transaction(in:db) {
            try SQLite.write(in:db,"DELETE FROM deletion_cleanup_batch")
            try SQLite.write(in:db,"INSERT INTO deletion_cleanup_batch SELECT j.seq FROM session_deletion_journal j WHERE j.purged=1 AND NOT EXISTS(SELECT 1 FROM sessions s WHERE s.id=j.session)")
        }
        guard try exists("SELECT 1 FROM deletion_cleanup_batch LIMIT 1") else { return }
        try reclaimDeletedContent()
        try SQLite.transaction(in:db) {
            try SQLite.write(in:db,"DELETE FROM session_deletion_journal WHERE seq IN(SELECT seq FROM deletion_cleanup_batch) AND purged=1 AND NOT EXISTS(SELECT 1 FROM sessions WHERE id=session_deletion_journal.session)")
            try SQLite.write(in:db,"DELETE FROM deletion_cleanup_batch")
        }
        // Only UUID intent metadata was written after the content checkpoint.
        _=sqlite3_wal_checkpoint_v2(db,nil,SQLITE_CHECKPOINT_TRUNCATE,nil,nil)
    }

    private func clearIntent(_ session:UUID) throws {
        try SQLite.write(in:db,"DELETE FROM session_deletion_journal WHERE session=?",[session.uuidString])
    }
    private func reclaimDeletedContent() throws {
        if try !exists("SELECT 1 FROM sessions LIMIT 1") { try SQLite.write(in:db,"VACUUM") }
        guard sqlite3_wal_checkpoint_v2(db,nil,SQLITE_CHECKPOINT_TRUNCATE,nil,nil)==SQLITE_OK else {
            throw SQLite.failure(in:db)
        }
    }
    private func audio(_ session:UUID) -> URL { directory.appendingPathComponent(session.uuidString,isDirectory:false) }
    private func quarantine(_ session:UUID) -> URL { directory.appendingPathComponent(".deleting-"+session.uuidString,isDirectory:false) }
    private func quarantineAudio(_ session:UUID) throws {
        let original=audio(session),retired=quarantine(session)
        if try pathExists(original) {
            guard try !pathExists(retired) else { throw LAIError.message("Hay dos archivos de audio para esta sesión. Se conservaron ambos para revisarlos.") }
            try FileManager.default.moveItem(at:original,to:retired)
        }
    }
    private func restoreAudio(_ session:UUID) throws {
        let original=audio(session),retired=quarantine(session)
        if try pathExists(retired) {
            guard try !pathExists(original) else { throw LAIError.message("Hay dos archivos de audio para esta sesión. Se conservaron ambos para revisarlos.") }
            try FileManager.default.moveItem(at:retired,to:original)
        }
    }
    private func pathExists(_ url:URL) throws -> Bool {
        var attributes=stat()
        if lstat(url.path,&attributes)==0 { return true }
        if errno==ENOENT || errno==ENOTDIR { return false }
        throw POSIXError(POSIXErrorCode(rawValue:errno) ?? .EIO)
    }
}
