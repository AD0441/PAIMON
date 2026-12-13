import Foundation
import CSQLite
import CryptoKit
public actor SessionStore {
    private let db: OpaquePointer
    public let directory: URL
    public init(directory: URL? = nil) throws {
        self.directory = directory ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("LocalAudioIntelligence", isDirectory: true)
        try FileManager.default.createDirectory(at: self.directory, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        var connection: OpaquePointer?
        guard sqlite3_open_v2(self.directory.appendingPathComponent("sessions.sqlite").path, &connection, SQLITE_OPEN_READWRITE|SQLITE_OPEN_CREATE|SQLITE_OPEN_FULLMUTEX, nil)==SQLITE_OK, let connection else {
            if let connection { sqlite3_close(connection) }
            throw LAIError.message("No se pudo abrir SQLite")
        }
        db=connection
        sqlite3_busy_timeout(connection, 3000)
        sqlite3_create_function_v2(connection,"lai_contains",2,SQLITE_UTF8|SQLITE_DETERMINISTIC,nil,{ context,_,values in
            guard let values,let a=sqlite3_value_text(values[0]),let b=sqlite3_value_text(values[1]) else { sqlite3_result_int(context,0); return }
            sqlite3_result_int(context,String(cString:a).range(of:String(cString:b),options:[.caseInsensitive,.diacriticInsensitive],locale:Locale(identifier:"es")) != nil ? 1:0)
        },nil,nil,nil)
        let schema="""
        PRAGMA journal_mode=WAL; PRAGMA foreign_keys=ON; PRAGMA secure_delete=ON;
        CREATE TABLE IF NOT EXISTS sessions(id TEXT PRIMARY KEY, created REAL NOT NULL, data TEXT NOT NULL);
        CREATE TABLE IF NOT EXISTS segments(seq INTEGER PRIMARY KEY AUTOINCREMENT, session TEXT NOT NULL REFERENCES sessions(id) ON DELETE CASCADE, id TEXT NOT NULL, start REAL NOT NULL, data TEXT NOT NULL, UNIQUE(session,id));
        CREATE INDEX IF NOT EXISTS segments_session ON segments(session,seq);
        CREATE TABLE IF NOT EXISTS summaries(seq INTEGER PRIMARY KEY AUTOINCREMENT, session TEXT NOT NULL REFERENCES sessions(id) ON DELETE CASCADE, data TEXT NOT NULL);
        CREATE INDEX IF NOT EXISTS summaries_session ON summaries(session,seq);
        CREATE INDEX IF NOT EXISTS sessions_created ON sessions(created DESC,id);
        CREATE TABLE IF NOT EXISTS findings(session TEXT NOT NULL REFERENCES sessions(id) ON DELETE CASCADE, template TEXT NOT NULL, key TEXT NOT NULL, kind TEXT NOT NULL, anchor TEXT NOT NULL, start REAL NOT NULL, data TEXT NOT NULL, revision INTEGER NOT NULL DEFAULT 0, PRIMARY KEY(session,template,key));
        CREATE INDEX IF NOT EXISTS findings_page ON findings(session,template,kind,start,key);
        CREATE INDEX IF NOT EXISTS findings_anchor ON findings(session,template,kind,anchor);
        CREATE TABLE IF NOT EXISTS finding_import(snapshot INTEGER PRIMARY KEY REFERENCES summaries(seq) ON DELETE CASCADE);
        CREATE TABLE IF NOT EXISTS summary_compactions(
            session TEXT NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
            cache_key TEXT NOT NULL, revision INTEGER NOT NULL, touched REAL NOT NULL,
            data TEXT NOT NULL, PRIMARY KEY(session,cache_key)
        );
        CREATE INDEX IF NOT EXISTS compactions_lru ON summary_compactions(session,touched);
        CREATE TRIGGER IF NOT EXISTS compaction_segment_update AFTER UPDATE OF data ON segments BEGIN
          DELETE FROM summary_compactions WHERE session=new.session;
        END;
        CREATE TRIGGER IF NOT EXISTS compaction_segment_delete AFTER DELETE ON segments BEGIN
          DELETE FROM summary_compactions WHERE session=old.session;
        END;
        CREATE TABLE IF NOT EXISTS summary_metrics(id TEXT PRIMARY KEY,session TEXT NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,created REAL NOT NULL,data TEXT NOT NULL);
        CREATE INDEX IF NOT EXISTS summary_metrics_session ON summary_metrics(session,created);
        CREATE TABLE IF NOT EXISTS session_review(session TEXT PRIMARY KEY REFERENCES sessions(id) ON DELETE CASCADE, transcript_revision INTEGER NOT NULL DEFAULT 0, audio_bookmark TEXT);
        CREATE TABLE IF NOT EXISTS assistant_turns(seq INTEGER PRIMARY KEY AUTOINCREMENT, id TEXT NOT NULL UNIQUE, session TEXT NOT NULL REFERENCES sessions(id) ON DELETE CASCADE, data TEXT NOT NULL);
        CREATE INDEX IF NOT EXISTS assistant_turns_session ON assistant_turns(session,seq);
        CREATE TABLE IF NOT EXISTS vocal_analysis(session TEXT NOT NULL REFERENCES sessions(id) ON DELETE CASCADE, source TEXT NOT NULL, updated REAL NOT NULL, data TEXT NOT NULL, PRIMARY KEY(session,source));
        CREATE TABLE IF NOT EXISTS transcript_review_suggestions(id TEXT PRIMARY KEY, session TEXT NOT NULL REFERENCES sessions(id) ON DELETE CASCADE, batch TEXT NOT NULL, data TEXT NOT NULL);
        CREATE INDEX IF NOT EXISTS transcript_review_session ON transcript_review_suggestions(session,batch);
        CREATE TABLE IF NOT EXISTS transcript_review_completed(session TEXT NOT NULL REFERENCES sessions(id) ON DELETE CASCADE, batch TEXT NOT NULL, PRIMARY KEY(session,batch));
        CREATE TABLE IF NOT EXISTS summary_final_jobs(session TEXT PRIMARY KEY REFERENCES sessions(id) ON DELETE CASCADE,created REAL NOT NULL);
        CREATE INDEX IF NOT EXISTS summary_jobs_queue ON summary_final_jobs(created,session);
        CREATE TABLE IF NOT EXISTS bookmarks(id TEXT PRIMARY KEY, session TEXT NOT NULL REFERENCES sessions(id) ON DELETE CASCADE, time REAL NOT NULL, data TEXT NOT NULL);
        CREATE INDEX IF NOT EXISTS bookmarks_session_time ON bookmarks(session,time,id);
        CREATE INDEX IF NOT EXISTS segments_session_time ON segments(session,start);
        CREATE TABLE IF NOT EXISTS discourse_jobs(session TEXT PRIMARY KEY REFERENCES sessions(id) ON DELETE CASCADE, created REAL NOT NULL);
        CREATE TABLE IF NOT EXISTS discourse_state(session TEXT PRIMARY KEY REFERENCES sessions(id) ON DELETE CASCADE, data TEXT NOT NULL);
        CREATE TABLE IF NOT EXISTS discourse_findings(session TEXT NOT NULL REFERENCES sessions(id) ON DELETE CASCADE, id TEXT NOT NULL, kind TEXT NOT NULL, topic TEXT NOT NULL, start REAL NOT NULL, data TEXT NOT NULL, PRIMARY KEY(session,id));
        CREATE INDEX IF NOT EXISTS discourse_page ON discourse_findings(session,kind,start,id);
        CREATE TABLE IF NOT EXISTS live_vocal(session TEXT NOT NULL REFERENCES sessions(id) ON DELETE CASCADE, id TEXT NOT NULL, start REAL NOT NULL, data TEXT NOT NULL, PRIMARY KEY(session,id));
        CREATE INDEX IF NOT EXISTS live_vocal_time ON live_vocal(session,start);
        CREATE VIRTUAL TABLE IF NOT EXISTS transcript_search USING fts5(text, tokenize='unicode61 remove_diacritics 2', prefix='2 3');
        INSERT INTO transcript_search(transcript_search,rank) VALUES('secure-delete',1);
        CREATE TRIGGER IF NOT EXISTS segment_search_insert AFTER INSERT ON segments BEGIN
          INSERT INTO transcript_search(rowid,text) VALUES(new.seq,json_extract(new.data,'$.text'));
        END;
        CREATE TRIGGER IF NOT EXISTS segment_search_update AFTER UPDATE OF data ON segments BEGIN
          DELETE FROM transcript_search WHERE rowid=old.seq;
          INSERT INTO transcript_search(rowid,text) VALUES(new.seq,json_extract(new.data,'$.text'));
        END;
        CREATE TRIGGER IF NOT EXISTS segment_search_delete AFTER DELETE ON segments BEGIN
          DELETE FROM transcript_search WHERE rowid=old.seq;
        END;
        CREATE TABLE IF NOT EXISTS search_backfill(id INTEGER PRIMARY KEY CHECK(id=1),cursor INTEGER NOT NULL,watermark INTEGER NOT NULL);
        INSERT OR IGNORE INTO search_backfill SELECT 1,0,COALESCE(MAX(seq),0) FROM segments;
        CREATE TABLE IF NOT EXISTS session_speakers(
            session TEXT NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
            id TEXT NOT NULL, number INTEGER NOT NULL, name TEXT, PRIMARY KEY(session,id)
        );
        CREATE TABLE IF NOT EXISTS speaker_turns(
            session TEXT NOT NULL, speaker TEXT NOT NULL, source TEXT NOT NULL,
            start REAL NOT NULL, end REAL NOT NULL, PRIMARY KEY(session,speaker,start,end),
            FOREIGN KEY(session,speaker) REFERENCES session_speakers(session,id) ON DELETE CASCADE
        );
        CREATE INDEX IF NOT EXISTS speaker_turns_time ON speaker_turns(session,source,start,end);
        CREATE TABLE IF NOT EXISTS transcript_sentiment(
            session TEXT PRIMARY KEY REFERENCES sessions(id) ON DELETE CASCADE,
            version INTEGER NOT NULL, stamp TEXT NOT NULL, data TEXT NOT NULL
        );
        CREATE TRIGGER IF NOT EXISTS sentiment_segment_insert AFTER INSERT ON segments BEGIN
          DELETE FROM transcript_sentiment WHERE session=new.session;
        END;
        CREATE TRIGGER IF NOT EXISTS sentiment_segment_update AFTER UPDATE ON segments BEGIN
          DELETE FROM transcript_sentiment WHERE session=new.session;
        END;
        CREATE TRIGGER IF NOT EXISTS sentiment_segment_delete AFTER DELETE ON segments BEGIN
          DELETE FROM transcript_sentiment WHERE session=old.session;
        END;
        CREATE TRIGGER IF NOT EXISTS sentiment_speaker_update AFTER UPDATE OF name ON session_speakers BEGIN
          DELETE FROM transcript_sentiment WHERE session=new.session;
        END;
        CREATE TRIGGER IF NOT EXISTS compaction_speaker_update AFTER UPDATE OF name ON session_speakers BEGIN
          DELETE FROM summary_compactions WHERE session=new.session;
        END;
        PRAGMA user_version=6;
        """
        guard sqlite3_exec(connection,schema,nil,nil,nil)==SQLITE_OK else { sqlite3_close(connection); throw LAIError.message("No se pudo crear la base de datos") }
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: self.directory.appendingPathComponent("sessions.sqlite").path)
    }
    isolated deinit { sqlite3_close(db) }
    private func encode<T: Encodable>(_ value: T) throws -> String { String(decoding:try JSONEncoder().encode(value),as:UTF8.self) }
    private func decode<T: Decodable>(_ type: T.Type, _ s: OpaquePointer, _ col: Int32 = 0) throws -> T {
        guard let p=sqlite3_column_text(s,col) else { throw SQLite.failure(in:db) }; return try JSONDecoder().decode(type,from:Data(String(cString:p).utf8))
    }
    public func save(_ session: Session) throws { try SQLite.write(in:db,"INSERT INTO sessions(id,created,data) VALUES(?,?,?) ON CONFLICT(id) DO UPDATE SET created=excluded.created,data=excluded.data",[session.id.uuidString,String(session.created.timeIntervalSince1970),try encode(session)]) }
    public func updateExistingSession(_ session:Session) throws -> Bool {
        try SQLite.write(in:db,"UPDATE sessions SET created=?,data=? WHERE id=?",
                  [String(session.created.timeIntervalSince1970),try encode(session),session.id.uuidString])
        return sqlite3_changes(db)>0
    }
    public func append(_ segment: TranscriptSegment) throws {
        guard segment.isFinal else { return }
        try SQLite.write(in:db,"INSERT INTO segments(session,id,start,data) VALUES(?,?,?,?) ON CONFLICT(session,id) DO UPDATE SET data=excluded.data,start=excluded.start",[segment.sessionID.uuidString,segment.id,String(segment.start),try encode(segment)])
    }
    func appendSpeakerTurns(_ turns:[SpeakerTurn],source:AudioSource,session:UUID) throws {
        guard !turns.isEmpty else { return }
        let sessionID=session.uuidString
        try SQLite.transaction(in:db) {
            for turn in turns.sorted(by:{$0.start==$1.start ? $0.speaker<$1.speaker : $0.start<$1.start}) {
                // The worker returns turns clipped to a ten-second window.
                guard turn.start.isFinite,turn.end.isFinite,turn.end>turn.start,turn.end-turn.start<=10.001 else { continue }
                try SQLite.write(in:db,"""
                    INSERT OR IGNORE INTO session_speakers(session,id,number)
                    SELECT ?,?,COALESCE(MAX(number),0)+1 FROM session_speakers WHERE session=?
                    """,[sessionID,turn.speaker,sessionID])
                try SQLite.write(in:db,"INSERT OR IGNORE INTO speaker_turns(session,speaker,source,start,end) VALUES(?,?,?,?,?)",
                          [sessionID,turn.speaker,source.rawValue,String(turn.start),String(turn.end)])
            }
        }
    }
    public func speakers(for segments:[TranscriptSegment],session:UUID) throws -> [String:SessionSpeaker] {
        var result:[String:SessionSpeaker]=[:]
        for segment in segments where segment.sessionID==session && segment.isFinal && segment.end>segment.start {
            // Query a short indexed interval for each row. A search page may
            // contain fragments from arbitrarily far apart in a long session.
            let row=try SQLite.statement(in:db,"""
                SELECT s.id,s.number,s.name,SUM(MIN(t.end,CAST(? AS REAL))-MAX(t.start,CAST(? AS REAL))) AS overlap
                FROM speaker_turns t JOIN session_speakers s ON s.session=t.session AND s.id=t.speaker
                WHERE t.session=? AND t.source=? AND t.start>=? AND t.start<? AND t.end>?
                GROUP BY t.speaker ORDER BY overlap DESC LIMIT 2
                """,values:[String(segment.end),String(segment.start),session.uuidString,segment.source.rawValue,
                            String(segment.start-10.01),String(segment.end),String(segment.start)])
            defer { sqlite3_finalize(row) }
            let status=sqlite3_step(row)
            if status==SQLITE_DONE { continue }
            guard status==SQLITE_ROW,let id=sqlite3_column_text(row,0) else { throw SQLite.failure(in:db) }
            let best=sqlite3_column_double(row,3)
            let duration=segment.end-segment.start
            guard best>=duration*0.5 else { continue }
            let speaker=SessionSpeaker(id:String(cString:id),number:Int(sqlite3_column_int(row,1)),name:sqlite3_column_text(row,2).map{String(cString:$0)})
            let next=sqlite3_step(row)
            guard next==SQLITE_ROW || next==SQLITE_DONE else { throw SQLite.failure(in:db) }
            if next==SQLITE_DONE || sqlite3_column_double(row,3)<duration*0.25 { result[segment.id]=speaker }
        }
        return result
    }
    public func renameSpeaker(session:UUID,id:String,name:String) throws {
        let trimmed=String(name.trimmingCharacters(in:.whitespacesAndNewlines).prefix(100))
        try SQLite.write(in:db,"UPDATE session_speakers SET name=NULLIF(?,'') WHERE session=? AND id=?",[trimmed,session.uuidString,id])
        guard sqlite3_changes(db)>0 else { throw LAIError.message("Este hablante ya no está en la sesión.") }
    }
    public func transcriptRevision(session:UUID) throws -> Int64 {
        let row=try SQLite.statement(in:db,"SELECT transcript_revision FROM session_review WHERE session=?",values:[session.uuidString])
        defer { sqlite3_finalize(row) }
        return sqlite3_step(row)==SQLITE_ROW ? sqlite3_column_int64(row,0):0
    }
    public func audioBookmark(session:UUID) throws -> Data? {
        let row=try SQLite.statement(in:db,"SELECT audio_bookmark FROM session_review WHERE session=?",values:[session.uuidString])
        defer { sqlite3_finalize(row) }
        guard sqlite3_step(row)==SQLITE_ROW,let value=sqlite3_column_text(row,0) else { return nil }
        return Data(base64Encoded:String(cString:value))
    }
    public func saveAudioBookmark(_ bookmark:Data,session:UUID) throws {
        try SQLite.transaction(in:db) {
            try SQLite.write(in:db,"DELETE FROM vocal_analysis WHERE session=?",[session.uuidString])
            try SQLite.write(in:db,"INSERT INTO session_review(session,audio_bookmark) VALUES(?,?) ON CONFLICT(session) DO UPDATE SET audio_bookmark=excluded.audio_bookmark",[session.uuidString,bookmark.base64EncodedString()])
        }
    }

    @discardableResult
    public func correctSegment(session:UUID,id:String,text:String, expectedText:String? = nil,
                               accepting review:TranscriptReviewSuggestion? = nil) throws -> TranscriptSegment {
        let corrected=text.trimmingCharacters(in:.whitespacesAndNewlines)
        guard !corrected.isEmpty else { throw LAIError.message("Escribe el texto del fragmento antes de guardar.") }
        return try SQLite.transaction(in:db) {
            guard let record=try self.session(id:session),!["recording","paused","importing"].contains(record.status) else {
                throw LAIError.message("Termina la sesión antes de corregir la transcripción.")
            }
            let row=try SQLite.statement(in:db,"SELECT data FROM segments WHERE session=? AND id=?",values:[session.uuidString,id])
            defer { sqlite3_finalize(row) }
            guard sqlite3_step(row)==SQLITE_ROW else { throw LAIError.message("El fragmento ya no está disponible.") }
            var segment=try decode(TranscriptSegment.self,row)
            if let expectedText, segment.text != expectedText {
                throw LAIError.message("La transcripción cambió. Revisa de nuevo antes de aceptar.")
            }
            if let review {
                let check=try SQLite.statement(in:db,"SELECT data FROM transcript_review_suggestions WHERE id=? AND session=?",values:[review.id,session.uuidString])
                defer { sqlite3_finalize(check) }
                guard sqlite3_step(check)==SQLITE_ROW,
                      try decode(TranscriptReviewSuggestion.self,check).state == .pending else {
                    throw LAIError.message("La sugerencia ya no está pendiente.")
                }
                try SQLite.write(in:db,"UPDATE transcript_review_suggestions SET data=? WHERE id=? AND session=?",
                          [try encode(review),review.id,session.uuidString])
            }
            if segment.text != corrected {
                let original=segment.originalText ?? segment.text
                segment.originalText=corrected==original ? nil:original
                segment.text=corrected
                try SQLite.write(in:db,"UPDATE segments SET data=? WHERE session=? AND id=?",[try encode(segment),session.uuidString,id])
                try SQLite.write(in:db,"INSERT INTO session_review(session,transcript_revision) VALUES(?,1) ON CONFLICT(session) DO UPDATE SET transcript_revision=transcript_revision+1",[session.uuidString])
            }
            return segment
        }
    }
    public func reviewNeighbors(session:UUID, sequence:Int64, source:AudioSource) throws -> [TranscriptSegment] {
        var result:[TranscriptSegment]=[]
        for ascending in [false,true] {
            let comparison=ascending ? ">" : "<"
            let order=ascending ? "ASC" : "DESC"
            let query=try SQLite.statement(in:db,"SELECT data FROM segments WHERE session=? AND seq \(comparison) ? AND json_extract(data,'$.source')=? ORDER BY seq \(order) LIMIT 2",
                                   values:[session.uuidString,String(sequence),source.rawValue])
            defer { sqlite3_finalize(query) }
            var values:[TranscriptSegment]=[]
            while sqlite3_step(query)==SQLITE_ROW { values.append(try decode(TranscriptSegment.self,query)) }
            result += ascending ? values:values.reversed()
        }
        return result
    }
    public func reviewWasCompleted(session:UUID,batch:String) throws -> Bool {
        let query=try SQLite.statement(in:db,"SELECT 1 FROM transcript_review_completed WHERE session=? AND batch=?",values:[session.uuidString,batch])
        defer { sqlite3_finalize(query) }
        return sqlite3_step(query)==SQLITE_ROW
    }
    public func reviewSuggestions(session:UUID,limit:Int=50,offset:Int=0) throws -> [TranscriptReviewSuggestion] {
        let query=try SQLite.statement(in:db,"SELECT data FROM transcript_review_suggestions WHERE session=? ORDER BY json_extract(data,'$.start'),id LIMIT ? OFFSET ?",
                               values:[session.uuidString,String(max(1,min(limit,100))),String(max(0,offset))])
        defer { sqlite3_finalize(query) }
        var values:[TranscriptReviewSuggestion]=[]
        while sqlite3_step(query)==SQLITE_ROW { values.append(try decode(TranscriptReviewSuggestion.self,query)) }
        return values
    }
    public func saveReviewBatch(_ suggestions:[TranscriptReviewSuggestion],session:UUID,batch:String,
                               segment:TranscriptSegment,expectedRevision:Int64,expectedContext:SessionContext? = nil) throws {
        try SQLite.transaction(in:db) {
            guard let record=try self.session(id:session),!["recording","paused","importing"].contains(record.status),
                  try transcriptRevision(session:session)==expectedRevision, record.context==expectedContext,
                  let current=try segmentByID(session:session,id:segment.id),current.text==segment.text else {
                throw LAIError.message("La transcripción cambió. Revisa de nuevo antes de aceptar.")
            }
            for suggestion in suggestions {
                guard suggestion.sessionID==session,suggestion.segmentID==segment.id,suggestion.sourceText==segment.text,
                      suggestion.batch==batch,suggestion.state == .pending else { throw LAIError.message("Sugerencia no válida.") }
                try SQLite.write(in:db,"INSERT OR IGNORE INTO transcript_review_suggestions(id,session,batch,data) VALUES(?,?,?,?)",
                          [suggestion.id,session.uuidString,batch,try encode(suggestion)])
            }
            try SQLite.write(in:db,"INSERT OR IGNORE INTO transcript_review_completed(session,batch) VALUES(?,?)",[session.uuidString,batch])
        }
    }
    public func rejectReview(id:String,session:UUID) throws {
        let query=try SQLite.statement(in:db,"SELECT data FROM transcript_review_suggestions WHERE id=? AND session=?",values:[id,session.uuidString])
        defer { sqlite3_finalize(query) }
        guard sqlite3_step(query)==SQLITE_ROW else { return }
        var review=try decode(TranscriptReviewSuggestion.self,query)
        guard review.state == .pending else { return }
        review.state = .rejected
        try SQLite.write(in:db,"UPDATE transcript_review_suggestions SET data=? WHERE id=? AND session=?",[try encode(review),id,session.uuidString])
    }
    public func acceptReview(id:String,session:UUID) throws -> TranscriptSegment {
        let query=try SQLite.statement(in:db,"SELECT data FROM transcript_review_suggestions WHERE id=? AND session=?",values:[id,session.uuidString])
        defer { sqlite3_finalize(query) }
        guard sqlite3_step(query)==SQLITE_ROW else { throw LAIError.message("La sugerencia ya no está disponible.") }
        var review=try decode(TranscriptReviewSuggestion.self,query)
        guard review.state == .pending,review.original != review.replacement else {
            throw LAIError.message("Esta propuesta requiere revisar el audio y corregir manualmente.")
        }
        let siblings=try SQLite.statement(in:db,"SELECT data FROM transcript_review_suggestions WHERE session=? AND batch=? AND json_extract(data,'$.state')='accepted'",
                                  values:[session.uuidString,review.batch])
        defer { sqlite3_finalize(siblings) }
        var previous:[TranscriptReviewSuggestion]=[]
        while sqlite3_step(siblings)==SQLITE_ROW { previous.append(try decode(TranscriptReviewSuggestion.self,siblings)) }
        let expected=try TranscriptReviewer.applying(previous,to:review.sourceText)
        let corrected=try TranscriptReviewer.applying(previous+[review],to:review.sourceText)
        review.state = .accepted
        return try correctSegment(session:session,id:review.segmentID,text:corrected,expectedText:expected,accepting:review)
    }
    private func segmentByID(session:UUID,id:String) throws -> TranscriptSegment? {
        let query=try SQLite.statement(in:db,"SELECT data FROM segments WHERE session=? AND id=?",values:[session.uuidString,id])
        defer { sqlite3_finalize(query) }
        return sqlite3_step(query)==SQLITE_ROW ? try decode(TranscriptSegment.self,query):nil
    }
    public func summaryNeedsRefresh(session:UUID) throws -> Bool {
        guard let snapshot=try latestSummary(session:session) else { return false }
        return (snapshot.transcriptRevision ?? 0) != (try transcriptRevision(session:session))
    }
    public func session(id:UUID) throws -> Session? {
        let s=try SQLite.statement(in:db,"SELECT data FROM sessions WHERE id=?",values:[id.uuidString]); defer { sqlite3_finalize(s) }
        return sqlite3_step(s)==SQLITE_ROW ? try decode(Session.self,s):nil
    }
    public func sessions(search: String = "",limit:Int=50,offset:Int=0) throws -> [Session] {
        let s=try SQLite.statement(in:db,"SELECT data FROM sessions WHERE (?='' OR lai_contains(json_extract(data,'$.title'),?)) ORDER BY created DESC,id LIMIT ? OFFSET ?",values:[search,search,String(max(1,min(200,limit))),String(max(0,offset))]); defer { sqlite3_finalize(s) }
        var result:[Session]=[]
        while sqlite3_step(s)==SQLITE_ROW { result.append(try decode(Session.self,s)) }; return result
    }
    public func recoverInterrupted() throws {
        let s=try SQLite.statement(in:db,"SELECT data FROM sessions WHERE json_extract(data,'$.status') IN ('recording','paused','importing')"); defer { sqlite3_finalize(s) }
        while sqlite3_step(s)==SQLITE_ROW { var session=try decode(Session.self,s); session.status="interrupted"; try save(session) }
    }
    public func segments(session: UUID, after: Int64 = 0, limit: Int = 200, search: String = "", newest: Bool = false, before: Int64 = Int64.max) throws -> [(Int64,TranscriptSegment)] {
        let order=newest ? "DESC" : "ASC"
        let s=try SQLite.statement(in:db,"SELECT seq,data FROM segments WHERE session=? AND seq>? AND seq<? AND (?='' OR lai_contains(json_extract(data,'$.text'),?)) ORDER BY seq \(order) LIMIT ?",values:[session.uuidString,String(after),String(before),search,search,String(limit)])
        defer { sqlite3_finalize(s) }; var result:[(Int64,TranscriptSegment)]=[]
        while sqlite3_step(s)==SQLITE_ROW { result.append((sqlite3_column_int64(s,0),try decode(TranscriptSegment.self,s,1))) }; return newest ? result.reversed() : result
    }
    struct SentimentStamp: Codable, Equatable, Sendable {
        let rows: Int
        let lastRow: Int64
        let revision: Int64
        let speakers: String
    }
    func sentimentStamp(session: UUID) throws -> SentimentStamp {
        let row=try SQLite.statement(in:db,"""
            SELECT count(*), COALESCE(max(seq), 0),
                (SELECT json_group_array(json_array(id,number,name))
                 FROM (SELECT id,number,name FROM session_speakers WHERE session=? ORDER BY id))
            FROM segments WHERE session=?
            """, values:[session.uuidString,session.uuidString])
        defer { sqlite3_finalize(row) }
        guard sqlite3_step(row)==SQLITE_ROW, let names=sqlite3_column_text(row,2) else { throw SQLite.failure(in:db) }
        let speakers=SHA256.hash(data:Data(String(cString:names).utf8)).description
        return SentimentStamp(rows:Int(sqlite3_column_int64(row,0)),lastRow:sqlite3_column_int64(row,1),
                              revision:try transcriptRevision(session:session),speakers:speakers)
    }
    public func sentimentNeedsRefresh(session: UUID) throws -> Bool {
        let row=try SQLite.statement(in:db,"SELECT version,stamp FROM transcript_sentiment WHERE session=?",values:[session.uuidString])
        defer { sqlite3_finalize(row) }
        guard sqlite3_step(row)==SQLITE_ROW else { return false }
        if Int(sqlite3_column_int(row,0)) != TranscriptSentiment.version { return true }
        return try decode(SentimentStamp.self,row,1) != sentimentStamp(session:session)
    }
    public func cachedSentiment(session: UUID) throws -> TranscriptSentiment? {
        let row=try SQLite.statement(in:db,"SELECT stamp,data FROM transcript_sentiment WHERE session=? AND version=?",
                              values:[session.uuidString,String(TranscriptSentiment.version)])
        defer { sqlite3_finalize(row) }
        guard sqlite3_step(row)==SQLITE_ROW else { return nil }
        guard try decode(SentimentStamp.self,row)==sentimentStamp(session:session) else { return nil }
        return try decode(TranscriptSentiment.self,row,1)
    }
    func saveSentiment(_ result: TranscriptSentiment, session: UUID, stamp: SentimentStamp) throws {
        try Task.checkCancellation()
        guard let record=try self.session(id:session), !["recording","paused","importing"].contains(record.status),
              try sentimentStamp(session:session)==stamp else {
            throw LAIError.message("La transcripción cambió. Vuelve a analizarla.")
        }
        try SQLite.write(in:db,"""
            INSERT INTO transcript_sentiment(session,version,stamp,data) VALUES(?,?,?,?)
            ON CONFLICT(session) DO UPDATE SET version=excluded.version,stamp=excluded.stamp,data=excluded.data
            """, [session.uuidString,String(TranscriptSentiment.version),try encode(stamp),try encode(result)])
    }
    public func processingProgress(session:UUID) throws -> SessionProcessingProgress {
        let snapshot=try latestSummary(session:session)
        var result=SessionProcessingProgress()
        let revision=try transcriptRevision(session:session)
        result.summaryNeedsRefresh=snapshot.map { ($0.transcriptRevision ?? 0) != revision } ?? false
        let cursor=result.summaryNeedsRefresh ? 0:(snapshot?.throughRow ?? 0)
        let s=try SQLite.statement(in:db,"SELECT MAX(CAST(json_extract(data,'$.end') AS REAL)),MAX(CASE WHEN seq<=? THEN CAST(json_extract(data,'$.end') AS REAL) ELSE 0 END),SUM(CASE WHEN seq>? AND json_extract(data,'$.duplicateOf') IS NULL THEN 1 ELSE 0 END),EXISTS(SELECT 1 FROM summary_final_jobs WHERE session=?) FROM segments WHERE session=?",values:[String(cursor),String(cursor),session.uuidString,session.uuidString])
        defer { sqlite3_finalize(s) }
        if sqlite3_step(s)==SQLITE_ROW {
            result.transcribedThrough=sqlite3_column_double(s,0)
            result.summarizedThrough=sqlite3_column_double(s,1)
            result.pendingSegments=Int(sqlite3_column_int64(s,2))
            result.finalQueued=sqlite3_column_int(s,3) != 0
        }
        result.isFinal=snapshot?.isFinal==true && result.pendingSegments==0 && !result.summaryNeedsRefresh
        return result
    }
    /// Facts and the cursor commit together. A failed generation never advances either.
    public func save(_ snapshot: SummarySnapshot,additionalFindings:[Finding]=[],replaceRegister:Bool=false) throws {
        try SQLite.transaction(in:db) {
            guard (snapshot.transcriptRevision ?? 0)==(try transcriptRevision(session:snapshot.sessionID)) else {
                throw LAIError.message("La transcripción cambió. Actualiza el resumen.")
            }
            if replaceRegister {
                let template=(snapshot.summaryTemplate ?? .meeting).rawValue
                try SQLite.write(in:db,"DELETE FROM findings WHERE session=? AND template=?",[snapshot.sessionID.uuidString,template])
                // Keep historical snapshots, but do not re-import obsolete
                // findings after an explicit rebuild or processing upgrade.
                try SQLite.write(in:db,"INSERT OR IGNORE INTO finding_import(snapshot) SELECT seq FROM summaries WHERE session=? AND COALESCE(json_extract(data,'$.summaryTemplate'),'meeting')=?",[snapshot.sessionID.uuidString,template])
            }
            try SQLite.write(in:db,"INSERT INTO summaries(session,data) VALUES(?,?)",[snapshot.sessionID.uuidString,try encode(snapshot)])
            let seq=sqlite3_last_insert_rowid(db)
            try importFindings(snapshot.findings+additionalFindings,session:snapshot.sessionID,template:snapshot.summaryTemplate ?? .meeting,revision:seq)
            try SQLite.write(in:db,"INSERT INTO finding_import(snapshot) VALUES(?)",[String(seq)])
            if snapshot.isFinal { try completeFinalSummary(session:snapshot.sessionID) }
        }
    }
    private func importFindings(_ values:[Finding],session:UUID,template:SummaryTemplate,revision:Int64) throws {
        for value in values where value.kind != .topic && value.kind != .overview {
            let anchor=try SQLite.statement(in:db,"SELECT data,key FROM findings WHERE session=? AND template=? AND kind=? AND anchor=?",values:[session.uuidString,template.rawValue,value.kind.rawValue,value.segmentID])
            defer { sqlite3_finalize(anchor) }
            var existingKey:String?
            while sqlite3_step(anchor)==SQLITE_ROW {
                let prior=try decode(Finding.self,anchor)
                if prior.id==value.id || EvidenceValidator.merge(previous:[prior],new:[value]).count==1,let key=sqlite3_column_text(anchor,1) { existingKey=String(cString:key); break }
            }
            let fingerprint=value.kind.rawValue+"|"+value.segmentID+"|"+SummaryGrounding.words(value.text).sorted().joined(separator:" ")+"|"+(value.owner ?? "")+"|"+(value.due ?? "")
            let key=existingKey ?? SHA256.hash(data:Data(fingerprint.utf8)).map{String(format:"%02x",$0)}.joined()
            // An old snapshot imported later must not overwrite a newer phrasing.
            try SQLite.write(in:db,"INSERT INTO findings(session,template,key,kind,anchor,start,data,revision) VALUES(?,?,?,?,?,?,?,?) ON CONFLICT(session,template,key) DO UPDATE SET data=excluded.data,revision=excluded.revision WHERE excluded.revision>findings.revision",[session.uuidString,template.rawValue,key,value.kind.rawValue,value.segmentID,String(value.start),try encode(value),String(revision)])
        }
    }
    /// Small resumable migration of historical snapshots, including facts evicted by older apps.
    public func indexNextFindingBatch(session:UUID?=nil,limit:Int=12) throws -> Bool {
        let query="SELECT s.seq,s.data FROM summaries s LEFT JOIN finding_import i ON i.snapshot=s.seq WHERE i.snapshot IS NULL"+(session == nil ? "":" AND s.session=?")+" ORDER BY s.seq LIMIT ?"
        let values=(session.map{[$0.uuidString]} ?? [])+[String(max(1,min(20,limit)))]
        let s=try SQLite.statement(in:db,query,values:values)
        defer { sqlite3_finalize(s) }
        var rows:[(Int64,SummarySnapshot)]=[]
        while sqlite3_step(s)==SQLITE_ROW { rows.append((sqlite3_column_int64(s,0),try decode(SummarySnapshot.self,s,1))) }
        guard !rows.isEmpty else { return true }
        try SQLite.transaction(in:db) {
            // Newer versions win if two snapshots describe the same fact.
            for (seq,snapshot) in rows.reversed() {
                try importFindings(snapshot.findings,session:snapshot.sessionID,template:snapshot.summaryTemplate ?? .meeting,revision:seq)
                try SQLite.write(in:db,"INSERT OR IGNORE INTO finding_import(snapshot) VALUES(?)",[String(seq)])
            }
        }
        return false
    }
    public func findings(session:UUID,template:SummaryTemplate,kind:FindingKind?=nil,kinds:[FindingKind]=[],limit:Int=120,offset:Int=0) throws -> [Finding] {
        let filter=kind.map{[$0]} ?? Array(Set(kinds))
        let clause=filter.isEmpty ? "":" AND kind IN ("+filter.map{_ in "?"}.joined(separator:",")+")"
        let s=try SQLite.statement(in:db,"SELECT data FROM findings WHERE session=? AND template=?"+clause+" ORDER BY start,key LIMIT ? OFFSET ?",values:[session.uuidString,template.rawValue]+filter.map(\.rawValue)+[String(max(1,min(200,limit))),String(max(0,offset))])
        defer { sqlite3_finalize(s) }; var result:[Finding]=[]
        while sqlite3_step(s)==SQLITE_ROW { result.append(try decode(Finding.self,s)) }; return result
    }
    /// A bounded view; the complete register stays on disk and is paged for export.
    public func reportFindings(session:UUID,template:SummaryTemplate,kinds:[FindingKind]=[],limit:Int=120,offset:Int=0) throws -> [Finding] {
        let memory=try latestSummary(session:session)?.findings.filter{$0.kind == .topic || $0.kind == .overview} ?? []
        return memory+(try findings(session:session,template:template,kinds:kinds,limit:limit,offset:offset))
    }
    public func finalContext(session:UUID,template:SummaryTemplate) throws -> [Finding] {
        var result:[Finding]=[]
        for kind in [FindingKind.decision,.task,.question,.concept] {
            let filter=[session.uuidString,template.rawValue,kind.rawValue]
            // Both index walks stop at three rows. The union only sorts and
            // deduplicates those six candidates, never the complete register.
            let rows=try SQLite.statement(in:db,"""
                WITH earliest AS (
                    SELECT start,key,data FROM findings WHERE session=? AND template=? AND kind=?
                    ORDER BY start,key LIMIT 3
                ), latest AS (
                    SELECT start,key,data FROM findings WHERE session=? AND template=? AND kind=?
                    ORDER BY start DESC,key DESC LIMIT 3
                )
                SELECT data FROM (SELECT * FROM earliest UNION SELECT * FROM latest)
                ORDER BY start,key
                """,values:filter+filter)
            defer { sqlite3_finalize(rows) }
            while sqlite3_step(rows)==SQLITE_ROW { result.append(try decode(Finding.self,rows)) }
        }
        return result
    }
    public func pendingContent(session:UUID,after:Int64) throws -> PendingSummaryContent {
        let s=try SQLite.statement(in:db,"SELECT COUNT(*),COALESCE(SUM(length(CAST(json_extract(data,'$.text') AS BLOB))),0) FROM segments WHERE session=? AND seq>? AND json_extract(data,'$.duplicateOf') IS NULL",values:[session.uuidString,String(after)])
        defer { sqlite3_finalize(s) }; guard sqlite3_step(s)==SQLITE_ROW else { return .init() }
        return .init(segments:Int(sqlite3_column_int64(s,0)),bytes:Int(sqlite3_column_int64(s,1)))
    }
    public func requestFinalSummary(session:UUID) throws {
        try SQLite.write(in:db,"INSERT OR IGNORE INTO summary_final_jobs(session,created) VALUES(?,?)",[session.uuidString,String(Date().timeIntervalSince1970)])
    }
    public func completeFinalSummary(session:UUID) throws { try SQLite.write(in:db,"DELETE FROM summary_final_jobs WHERE session=?",[session.uuidString]) }
    public func pendingFinalSession() throws -> Session? { try pendingFinalSessions(limit:1).first }
    public func pendingFinalSessions(limit:Int=50) throws -> [Session] {
        try pendingFinalJobs(limit:limit).map(\.session)
    }
    public func pendingFinalSummaryWatermark() throws -> SummaryJobCursor? {
        let row=try SQLite.statement(in:db,"SELECT created,session FROM summary_final_jobs ORDER BY created DESC,session DESC LIMIT 1")
        defer { sqlite3_finalize(row) }
        guard sqlite3_step(row)==SQLITE_ROW else { return nil }
        guard let text=sqlite3_column_text(row,1),let id=UUID(uuidString:String(cString:text)) else {
            throw LAIError.message("El registro de resumen pendiente no es válido")
        }
        return .init(created:sqlite3_column_double(row,0),session:id)
    }
    public func pendingFinalJobs(after:SummaryJobCursor?=nil,through:SummaryJobCursor?=nil,limit:Int=50) throws -> [SummaryFinalJob] {
        var clauses:[String]=[]
        var values:[String]=[]
        if let after {
            clauses.append("(j.created,j.session) > (CAST(? AS REAL),?)")
            values += [String(after.created),after.session.uuidString]
        }
        if let through {
            clauses.append("(j.created,j.session) <= (CAST(? AS REAL),?)")
            values += [String(through.created),through.session.uuidString]
        }
        let filter=clauses.isEmpty ? "":" WHERE "+clauses.joined(separator:" AND ")
        values.append(String(max(1,min(limit,50))))
        let rows=try SQLite.statement(in:db,"SELECT s.data,j.created FROM summary_final_jobs j JOIN sessions s ON s.id=j.session"+filter+" ORDER BY j.created,j.session LIMIT ?",values:values)
        defer { sqlite3_finalize(rows) }
        var jobs:[SummaryFinalJob]=[]
        while sqlite3_step(rows)==SQLITE_ROW {
            let record=try decode(Session.self,rows)
            jobs.append(.init(session:record,cursor:.init(created:sqlite3_column_double(rows,1),session:record.id)))
        }
        return jobs
    }
    public func save(_ metrics:SummaryRunMetrics) throws {
        try SQLite.write(in:db,"INSERT INTO summary_metrics(id,session,created,data) VALUES(?,?,?,?)",[metrics.id.uuidString,metrics.sessionID.uuidString,String(metrics.created.timeIntervalSince1970),try encode(metrics)])
        try SQLite.write(in:db,"DELETE FROM summary_metrics WHERE id IN (SELECT id FROM summary_metrics ORDER BY created DESC LIMIT -1 OFFSET 2000)",[])
    }
    public func summaryMetrics(session:UUID) throws -> [SummaryRunMetrics] {
        let s=try SQLite.statement(in:db,"SELECT data FROM summary_metrics WHERE session=? ORDER BY created DESC LIMIT 200",values:[session.uuidString]); defer { sqlite3_finalize(s) }; var result:[SummaryRunMetrics]=[]
        while sqlite3_step(s)==SQLITE_ROW { result.append(try decode(SummaryRunMetrics.self,s)) }; return result
    }
    public func overlappingSegment(session: UUID, source: AudioSource, from start: Double, to end: Double) throws -> TranscriptSegment? {
        let row = try SQLite.statement(in:db,"""
            SELECT data FROM segments
            WHERE session=? AND start < CAST(? AS REAL) AND json_extract(data,'$.source')=?
              AND CAST(json_extract(data,'$.end') AS REAL) > CAST(? AS REAL)
            ORDER BY start DESC LIMIT 1
            """, values: [session.uuidString, String(end), source.rawValue, String(start)])
        defer { sqlite3_finalize(row) }
        let status = sqlite3_step(row)
        if status == SQLITE_DONE { return nil }
        guard status == SQLITE_ROW else { throw SQLite.failure(in:db) }
        return try decode(TranscriptSegment.self, row)
    }
    public func segmentWindow(session:UUID,segmentID:String) throws -> [(Int64,TranscriptSegment)] {
        let s=try SQLite.statement(in:db,"SELECT seq FROM segments WHERE session=? AND id=?",values:[session.uuidString,segmentID]); defer { sqlite3_finalize(s) }
        guard sqlite3_step(s)==SQLITE_ROW else { return [] }
        let anchor=sqlite3_column_int64(s,0)
        return try segments(session:session,limit:150,newest:true,before:anchor+1)+segments(session:session,after:anchor,limit:150)
    }
    func assistantContext(session: Session, keywords: [String], anchors: [String]) throws -> (segments: [TranscriptSegment], count: Int) {
        let id = session.id.uuidString
        let countRow = try SQLite.statement(in:db,"SELECT count(*) FROM segments WHERE session=?", values: [id])
        defer { sqlite3_finalize(countRow) }
        guard sqlite3_step(countRow) == SQLITE_ROW else { throw SQLite.failure(in:db) }
        let count = Int(sqlite3_column_int64(countRow, 0))
        guard count > 0 else { return ([], 0) }

        var result: [TranscriptSegment] = []
        var included: Set<String> = []
        let limit = 12
        func collect(_ sql: String, values: [String]) throws {
            let row = try SQLite.statement(in:db,sql, values: values)
            defer { sqlite3_finalize(row) }
            while result.count < limit {
                try Task.checkCancellation()
                let status = sqlite3_step(row)
                if status == SQLITE_DONE { break }
                guard status == SQLITE_ROW else { throw SQLite.failure(in:db) }
                let segment = try decode(TranscriptSegment.self, row)
                if segment.isFinal, segment.duplicateOf == nil, !segment.text.isEmpty, included.insert(segment.id).inserted {
                    result.append(segment)
                }
            }
        }

        if count <= limit {
            try collect("SELECT data FROM segments WHERE session=? ORDER BY seq", values: [id])
            return (result, count)
        }
        if !keywords.isEmpty {
            let match = keywords.prefix(8).map { "\"\($0)\"*" }.joined(separator: " OR ")
            try collect("""
                SELECT g.data FROM transcript_search JOIN segments g ON g.seq=transcript_search.rowid
                WHERE transcript_search MATCH ? AND g.session=? AND json_extract(g.data,'$.duplicateOf') IS NULL
                ORDER BY transcript_search.rank LIMIT 7
                """, values: [match, id])
        }
        let summaryAnchors = try reportFindings(session: session.id, template: session.template,
                                               kinds: [.decision, .task, .idea, .conclusion], limit: 5)
            .map(\.segmentID)
        for anchor in Array(anchors.prefix(3)) + summaryAnchors where result.count < 9 && !included.contains(anchor) {
            try collect("SELECT data FROM segments WHERE session=? AND id=?", values: [id, anchor])
        }
        let slots = limit - result.count
        for index in 0..<slots {
            let offset = slots == 1 ? count / 2 : index * (count - 1) / (slots - 1)
            try collect("SELECT data FROM segments WHERE session=? ORDER BY seq LIMIT 1 OFFSET ?", values: [id, String(offset)])
        }
        return (result, count)
    }
    public func latestSummary(session: UUID) throws -> SummarySnapshot? {
        let s=try SQLite.statement(in:db,"SELECT data FROM summaries WHERE session=? ORDER BY seq DESC LIMIT 1",values:[session.uuidString]); defer { sqlite3_finalize(s) }
        return sqlite3_step(s)==SQLITE_ROW ? try decode(SummarySnapshot.self,s) : nil
    }
    /// Bounded migration work. New transcript rows are indexed by triggers immediately.
    public func indexNextSearchBatch(limit:Int=100) throws -> Bool {
        let state=try SQLite.statement(in:db,"SELECT cursor,watermark FROM search_backfill WHERE id=1"); defer { sqlite3_finalize(state) }
        guard sqlite3_step(state)==SQLITE_ROW else { return true }
        let cursor=sqlite3_column_int64(state,0),watermark=sqlite3_column_int64(state,1)
        if cursor>=watermark { return true }
        let rows=try segmentsForIndex(after:cursor,through:watermark,limit:max(1,min(200,limit)))
        return try SQLite.transaction(in:db) {
            for (seq,text) in rows { try SQLite.write(in:db,"INSERT OR REPLACE INTO transcript_search(rowid,text) VALUES(?,?)",[String(seq),text]) }
            let end=rows.last?.0 ?? watermark
            try SQLite.write(in:db,"UPDATE search_backfill SET cursor=? WHERE id=1",[String(end)])
            return end>=watermark || rows.isEmpty
        }
    }
    private func segmentsForIndex(after:Int64,through:Int64,limit:Int) throws -> [(Int64,String)] {
        let s=try SQLite.statement(in:db,"SELECT seq,json_extract(data,'$.text') FROM segments WHERE seq>? AND seq<=? ORDER BY seq LIMIT ?",values:[String(after),String(through),String(limit)])
        defer { sqlite3_finalize(s) }; var rows:[(Int64,String)]=[]
        while sqlite3_step(s)==SQLITE_ROW {
            if let text=sqlite3_column_text(s,1) { rows.append((sqlite3_column_int64(s,0),String(cString:text))) }
        }
        return rows
    }
    public func searchTranscripts(_ query:String,limit:Int=50) throws -> [TranscriptSearchHit] {
        let words=String(query.prefix(512)).components(separatedBy:CharacterSet.alphanumerics.inverted).filter{!$0.isEmpty}.prefix(8)
        guard !words.isEmpty else { return [] }
        // SQLite invokes this callback synchronously. Its context lives until the
        // handler is removed, before this actor method returns. Bound broad queries
        // so they cannot monopolize the connection used for incremental writes.
        let deadline=UnsafeMutablePointer<UInt64>.allocate(capacity:1)
        deadline.initialize(to:DispatchTime.now().uptimeNanoseconds+50_000_000)
        sqlite3_progress_handler(db,1000,{ context in
            guard let context else { return 0 }
            return DispatchTime.now().uptimeNanoseconds>context.assumingMemoryBound(to:UInt64.self).pointee ? 1:0
        },deadline)
        defer { sqlite3_progress_handler(db,0,nil,nil); deadline.deinitialize(count:1); deadline.deallocate() }
        let match=words.map{"\"\(String($0.prefix(64)))\"*"}.joined(separator:" AND ")
        let s=try SQLite.statement(in:db,"""
        SELECT g.seq,g.session,s.data,g.id,g.start,json_extract(g.data,'$.source'),snippet(transcript_search,0,'','',' … ',22)
        FROM transcript_search JOIN segments g ON g.seq=transcript_search.rowid JOIN sessions s ON s.id=g.session
        WHERE transcript_search MATCH ? ORDER BY transcript_search.rank LIMIT ?
        """,values:[match,String(max(1,min(100,limit)))])
        defer { sqlite3_finalize(s) }; var result:[TranscriptSearchHit]=[]
        var status=sqlite3_step(s)
        while status==SQLITE_ROW {
            let session=try decode(Session.self,s,2)
            if let id=sqlite3_column_text(s,3),let source=sqlite3_column_text(s,5),let text=sqlite3_column_text(s,6) {
                result.append(.init(id:sqlite3_column_int64(s,0),sessionID:session.id,title:session.title,created:session.created,segmentID:String(cString:id),source:AudioSource(rawValue:String(cString:source)) ?? .system,start:sqlite3_column_double(s,4),snippet:String(String(cString:text).prefix(600))))
            }
            status=sqlite3_step(s)
        }
        if status==SQLITE_INTERRUPT { throw LAIError.message("La búsqueda es demasiado amplia. Añade otra palabra.") }
        guard status==SQLITE_DONE else { throw SQLite.failure(in:db) }
        return result
    }
    public func save(_ bookmark:SessionBookmark) throws {
        var value=bookmark; value.note=String(value.note.prefix(2000)); value.time=max(0,value.time.isFinite ? value.time:0)
        try SQLite.write(in:db,"INSERT INTO bookmarks(id,session,time,data) VALUES(?,?,?,?) ON CONFLICT(id) DO UPDATE SET data=excluded.data,time=excluded.time",[value.id.uuidString,value.sessionID.uuidString,String(value.time),try encode(value)])
    }
    public func bookmarks(session:UUID,limit:Int=100,offset:Int=0) throws -> [SessionBookmark] {
        let s=try SQLite.statement(in:db,"SELECT data FROM bookmarks WHERE session=? ORDER BY time,id LIMIT ? OFFSET ?",values:[session.uuidString,String(max(1,min(200,limit))),String(max(0,offset))])
        defer { sqlite3_finalize(s) }; var result:[SessionBookmark]=[]
        while sqlite3_step(s)==SQLITE_ROW { result.append(try decode(SessionBookmark.self,s)) }
        return result
    }
    public func deleteBookmark(_ id:UUID) throws { try SQLite.write(in:db,"DELETE FROM bookmarks WHERE id=?",[id.uuidString]) }
    public func bookmarkPage(containing bookmark:SessionBookmark) throws -> Int {
        let s=try SQLite.statement(in:db,"SELECT COUNT(*) FROM bookmarks WHERE session=? AND (time,id)<(?,?)",values:[bookmark.sessionID.uuidString,String(bookmark.time),bookmark.id.uuidString]); defer { sqlite3_finalize(s) }
        return sqlite3_step(s)==SQLITE_ROW ? Int(sqlite3_column_int64(s,0))/100:0
    }
    public func segmentID(session:UUID,at time:Double) throws -> String? {
        let s=try SQLite.statement(in:db,"SELECT id FROM segments WHERE session=? AND start<=? ORDER BY start DESC LIMIT 1",values:[session.uuidString,String(time)])
        defer { sqlite3_finalize(s) }
        if sqlite3_step(s)==SQLITE_ROW,let id=sqlite3_column_text(s,0) { return String(cString:id) }
        let first=try segments(session:session,limit:1)
        return first.first?.1.id
    }
    public func delete(session: UUID) throws {
        let folder=directory.appendingPathComponent(session.uuidString,isDirectory:true)
        if FileManager.default.fileExists(atPath:folder.path) { try FileManager.default.removeItem(at:folder) }
        try SQLite.write(in:db,"DELETE FROM sessions WHERE id=?",[session.uuidString])
        // Keep free pages reusable while history remains. Reclaim them once the
        // last session is removed without rewriting any surviving transcripts.
        let remaining=try SQLite.statement(in:db,"SELECT 1 FROM sessions LIMIT 1")
        let status=sqlite3_step(remaining)
        sqlite3_finalize(remaining)
        guard status==SQLITE_ROW || status==SQLITE_DONE else { throw SQLite.failure(in:db) }
        if status==SQLITE_DONE { try SQLite.write(in:db,"VACUUM",[]) }
        guard sqlite3_wal_checkpoint_v2(db,nil,SQLITE_CHECKPOINT_TRUNCATE,nil,nil)==SQLITE_OK else { throw SQLite.failure(in:db) }
    }
}


extension SessionStore {
    public func lastTranscriptRow(session:UUID) throws -> Int64 {
        let row=try SQLite.statement(in:db,"SELECT COALESCE(MAX(seq),0) FROM segments WHERE session=?",values:[session.uuidString])
        defer { sqlite3_finalize(row) }
        guard sqlite3_step(row)==SQLITE_ROW else { throw SQLite.failure(in:db) }
        return sqlite3_column_int64(row,0)
    }
    public func discourseState(session:UUID) throws -> DiscourseState? {
        let row=try SQLite.statement(in:db,"SELECT data FROM discourse_state WHERE session=?",values:[session.uuidString])
        defer { sqlite3_finalize(row) }
        return sqlite3_step(row)==SQLITE_ROW ? try decode(DiscourseState.self,row):nil
    }
    public func discourseFindings(session:UUID,kinds:[DiscourseKind]=[],limit:Int=120,offset:Int=0,newest:Bool=false,topic:String?=nil) throws -> [DiscourseFinding] {
        let filter=(kinds.isEmpty ? "" : " AND kind IN ("+Array(repeating:"?",count:kinds.count).joined(separator:",")+")") + (topic==nil ? "":" AND topic=?")
        let order=newest ? "DESC":"ASC"
        let row=try SQLite.statement(in:db,"SELECT data FROM discourse_findings WHERE session=?"+filter+" ORDER BY start \(order),id LIMIT ? OFFSET ?",
                             values:[session.uuidString]+kinds.map(\.rawValue)+(topic.map{[$0]} ?? [])+[String(max(1,min(200,limit))),String(max(0,offset))])
        defer { sqlite3_finalize(row) }
        var result:[DiscourseFinding]=[]
        while sqlite3_step(row)==SQLITE_ROW { result.append(try decode(DiscourseFinding.self,row)) }
        return result
    }
    public func discourseTopics(session:UUID,limit:Int=100,offset:Int=0) throws -> [DiscourseTopic] {
        let row=try SQLite.statement(in:db,"""
            SELECT topic,MIN(json_extract(data,'$.topic')),MAX(json_extract(data,'$.parentTopic')),
                   MIN(start),MAX(start),COUNT(*) FROM discourse_findings
            WHERE session=? AND topic<>'' GROUP BY topic ORDER BY MIN(start) LIMIT ? OFFSET ?
            """,values:[session.uuidString,String(max(1,min(100,limit))),String(max(0,offset))])
        defer { sqlite3_finalize(row) }
        var result:[DiscourseTopic]=[]
        while sqlite3_step(row)==SQLITE_ROW {
            func string(_ column:Int32)->String { sqlite3_column_text(row,column).map{String(cString:$0)} ?? "" }
            result.append(.init(id:string(0),title:string(1),parent:string(2),
                first:sqlite3_column_double(row,3),last:sqlite3_column_double(row,4),mentions:Int(sqlite3_column_int(row,5))))
        }
        return result
    }
    public func commitDiscourse(_ findings:[DiscourseFinding],session:Session,stamp:String,revision:Int64,
                                through:Int64,final:Bool,rejected:Int) throws {
        try SQLite.transaction(in:db) {
            guard let record=try self.session(id:session.id),record.context==session.context,
                  try transcriptRevision(session:session.id)==revision else {
                throw LAIError.message("La transcripción o el contexto cambió. Actualiza el análisis.")
            }
            let previous=try discourseState(session:session.id)
            if previous?.stamp != stamp { try SQLite.write(in:db,"DELETE FROM discourse_findings WHERE session=?",[session.id.uuidString]) }
            var state=previous?.stamp==stamp ? previous! : DiscourseState(stamp:stamp,through:0,final:false,rejected:0,updated:Date())
            for finding in findings {
                guard !finding.evidence.isEmpty, finding.evidence.allSatisfy({ evidence in
                    guard let segment=try? segmentByID(session:session.id,id:evidence.segmentID) else { return false }
                    return segment.text.range(of:evidence.quote,options:.literal) != nil && segment.start==evidence.start && segment.end==evidence.end
                }) else { throw LAIError.message("El análisis contiene una cita que ya no coincide.") }
                let topic=finding.topic.folding(options:[.caseInsensitive,.diacriticInsensitive],locale:Locale(identifier:"es")).trimmingCharacters(in:.whitespacesAndNewlines)
                try SQLite.write(in:db,"INSERT OR REPLACE INTO discourse_findings(session,id,kind,topic,start,data) VALUES(?,?,?,?,?,?)",
                          [session.id.uuidString,finding.id,finding.kind.rawValue,topic,String(finding.start),try encode(finding)])
            }
            state.through=max(state.through,through)
            let latest=try lastTranscriptRow(session:session.id)
            state.final=final && !["recording","paused","importing"].contains(record.status) && state.through >= latest
            state.rejected+=rejected
            state.updated=Date()
            try SQLite.write(in:db,"INSERT OR REPLACE INTO discourse_state(session,data) VALUES(?,?)",[session.id.uuidString,try encode(state)])
        }
    }
    public func participation(session:UUID) throws -> [SpeakerParticipation] {
        let row=try SQLite.statement(in:db,"""
            SELECT t.source,s.id,s.name,s.number,t.start,t.end FROM speaker_turns t
            JOIN session_speakers s ON s.session=t.session AND s.id=t.speaker
            WHERE t.session=? ORDER BY t.source,s.id,t.start,t.end
            """,values:[session.uuidString])
        defer { sqlite3_finalize(row) }
        var result:[SpeakerParticipation]=[]
        var current:SpeakerParticipation?
        var lastEnd = -Double.infinity
        var turnSeconds=0.0
        while sqlite3_step(row)==SQLITE_ROW {
            guard let sourceText=sqlite3_column_text(row,0),let source=AudioSource(rawValue:String(cString:sourceText)),
                  let identifier=sqlite3_column_text(row,1) else { continue }
            let id=source.rawValue+":"+String(cString:identifier)
            let start=sqlite3_column_double(row,4),end=sqlite3_column_double(row,5)
            guard start.isFinite,end.isFinite,start>=0,end>start else { continue }
            if current?.id != id {
                if var value=current { value.longestTurn=max(value.longestTurn,turnSeconds); result.append(value) }
                current=SpeakerParticipation(id:id,name:sqlite3_column_text(row,2).map{String(cString:$0)},
                    number:Int(sqlite3_column_int(row,3)),source:source,seconds:0,turns:0,longestTurn:0)
                lastEnd = -.infinity; turnSeconds=0
            }
            if start > lastEnd+0.25 {
                let longest=max(current?.longestTurn ?? 0,turnSeconds)
                current?.longestTurn=longest
                current?.turns += 1; turnSeconds=0
            }
            let added=max(0,end-max(start,lastEnd))
            current?.seconds += added; turnSeconds += added
            lastEnd=max(lastEnd,end)
        }
        if var value=current { value.longestTurn=max(value.longestTurn,turnSeconds); result.append(value) }
        return result
    }
}


extension SessionStore {
    public func saveLiveVocal(_ result:LiveVocalResult) throws {
        guard try session(id:result.sessionID) != nil,result.start.isFinite,result.end.isFinite,
              result.end>result.start,result.level.isFinite,result.quietPercent.isFinite else {
            throw LAIError.message("El resultado vocal no tiene una sesión válida.")
        }
        try SQLite.write(in:db,"INSERT OR REPLACE INTO live_vocal(session,id,start,data) VALUES(?,?,?,?)",
                  [result.sessionID.uuidString,result.id,String(result.start),try encode(result)])
    }
    public func liveVocalResults(session:UUID,limit:Int=120,offset:Int=0) throws -> [LiveVocalResult] {
        let row=try SQLite.statement(in:db,"SELECT data FROM live_vocal WHERE session=? ORDER BY start DESC,id LIMIT ? OFFSET ?",
                             values:[session.uuidString,String(max(1,min(200,limit))),String(max(0,offset))])
        defer { sqlite3_finalize(row) }
        var result:[LiveVocalResult]=[]
        while sqlite3_step(row)==SQLITE_ROW { result.append(try decode(LiveVocalResult.self,row)) }
        return result
    }
}


extension SessionStore {
    public func requestFinalDiscourse(session:UUID) throws {
        try SQLite.write(in:db,"INSERT OR IGNORE INTO discourse_jobs(session,created) SELECT id,? FROM sessions WHERE id=?",
                  [String(Date().timeIntervalSince1970),session.uuidString])
    }
    public func pendingDiscourseSession() throws -> UUID? {
        let row=try SQLite.statement(in:db,"SELECT j.session FROM discourse_jobs j JOIN sessions s ON s.id=j.session WHERE json_extract(s.data,'$.status') NOT IN ('recording','paused','importing') ORDER BY j.created LIMIT 1")
        defer { sqlite3_finalize(row) }
        guard sqlite3_step(row)==SQLITE_ROW,let value=sqlite3_column_text(row,0) else { return nil }
        return UUID(uuidString:String(cString:value))
    }
    public func clearDiscourseJob(session:UUID) throws {
        try SQLite.write(in:db,"DELETE FROM discourse_jobs WHERE session=?",[session.uuidString])
    }
}


extension SessionStore {
    public func discourseRelated(session:UUID,target:String) throws -> [DiscourseFinding] {
        let row=try SQLite.statement(in:db,"SELECT data FROM discourse_findings WHERE session=? AND json_extract(data,'$.target')=? ORDER BY start LIMIT 40",values:[session.uuidString,target])
        defer { sqlite3_finalize(row) }
        var result:[DiscourseFinding]=[]
        while sqlite3_step(row)==SQLITE_ROW { result.append(try decode(DiscourseFinding.self,row)) }
        return result
    }
    public func discourseFinding(session:UUID,id:String) throws -> DiscourseFinding? {
        let row=try SQLite.statement(in:db,"SELECT data FROM discourse_findings WHERE session=? AND id=?",values:[session.uuidString,id])
        defer { sqlite3_finalize(row) }
        return sqlite3_step(row)==SQLITE_ROW ? try decode(DiscourseFinding.self,row):nil
    }
}


extension SessionStore {
    public func transcriptEvidence(session:UUID,source:AudioSource,start:Double,end:Double) throws -> TranscriptSegment? {
        let row=try SQLite.statement(in:db,"SELECT data FROM segments WHERE session=? AND json_extract(data,'$.source')=? AND start<? AND CAST(json_extract(data,'$.end') AS REAL)>? ORDER BY ABS(start-?) LIMIT 1",
                             values:[session.uuidString,source.rawValue,String(end),String(start),String(start)])
        defer { sqlite3_finalize(row) }
        return sqlite3_step(row)==SQLITE_ROW ? try decode(TranscriptSegment.self,row):nil
    }
}


extension SessionStore {
    public func discourseContext(session:UUID,terms:[String]) throws -> [DiscourseFinding] {
        let terms=Array(terms.prefix(6))
        let score=terms.isEmpty ? "length(id)*0" : terms.map { _ in "CASE WHEN lai_contains(json_extract(data,'$.text'),?) THEN 1 ELSE 0 END" }.joined(separator:"+")
        let row=try SQLite.statement(in:db,"SELECT data FROM discourse_findings WHERE session=? AND kind IN ('topic','proposal','question') ORDER BY ("+score+") DESC,start DESC LIMIT 12",
                             values:[session.uuidString]+terms)
        defer { sqlite3_finalize(row) }
        var result:[DiscourseFinding]=[]
        while sqlite3_step(row)==SQLITE_ROW { result.append(try decode(DiscourseFinding.self,row)) }
        return result
    }
}

extension SessionStore {
    public func saveAssistantTurn(_ turn: AssistantTurn) throws {
        try Task.checkCancellation()
        guard try session(id: turn.sessionID) != nil,
              try transcriptRevision(session: turn.sessionID) == turn.transcriptRevision,
              (1...500).contains(turn.question.count), (turn.reply.text?.count ?? 0) <= 2400,
              turn.reply.evidence.count <= 4,
              turn.reply.text == nil || !turn.reply.evidence.isEmpty,
              turn.reply.evidence.allSatisfy({ evidence in
                  guard let segment = try? segmentByID(session: turn.sessionID, id: evidence.segmentID) else { return false }
                  return segment.text.range(of: evidence.quote, options: .literal) != nil && !evidence.quote.isEmpty
                    && evidence.start == segment.start && evidence.end == segment.end
              }) else { throw LAIError.message("La transcripción cambió o la respuesta no tiene citas válidas.") }
        try SQLite.write(in:db,"INSERT OR IGNORE INTO assistant_turns(id,session,data) VALUES(?,?,?)",
                  [turn.id.uuidString, turn.sessionID.uuidString, try encode(turn)])
    }
    public func assistantTurns(session: UUID, limit: Int = 50, offset: Int = 0, newest: Bool = false) throws -> [AssistantTurn] {
        let row = try SQLite.statement(in:db,"SELECT data FROM assistant_turns WHERE session=? ORDER BY seq "+(newest ? "DESC":"ASC")+" LIMIT ? OFFSET ?",
            values: [session.uuidString, String(max(1,min(100,limit))), String(max(0,offset))])
        defer { sqlite3_finalize(row) }
        var result: [AssistantTurn] = []
        while sqlite3_step(row) == SQLITE_ROW { result.append(try decode(AssistantTurn.self,row)) }
        return newest ? result.reversed() : result
    }
    public func assistantExportStamp(session: UUID) throws -> String {
        let row = try SQLite.statement(in:db,"SELECT COUNT(*),COALESCE(MAX(seq),0) FROM assistant_turns WHERE session=?",values:[session.uuidString])
        defer { sqlite3_finalize(row) }
        guard sqlite3_step(row) == SQLITE_ROW else { throw SQLite.failure(in:db) }
        return "\(sqlite3_column_int64(row,0))-\(sqlite3_column_int64(row,1))"
    }
    public func sentimentForExport(session: UUID) throws -> SavedSentiment? {
        let row = try SQLite.statement(in:db,"SELECT version,stamp,data FROM transcript_sentiment WHERE session=?", values: [session.uuidString])
        defer { sqlite3_finalize(row) }
        guard sqlite3_step(row) == SQLITE_ROW else { return nil }
        return SavedSentiment(version:Int(sqlite3_column_int(row,0)),
            matchesCurrentTranscript:try decode(SentimentStamp.self,row,1) == sentimentStamp(session:session),
            report:try decode(TranscriptSentiment.self,row,2))
    }
    public func savedVocalAnalysis(session: UUID) throws -> [SavedVocalAnalysis] {
        let row = try SQLite.statement(in:db,"SELECT data FROM vocal_analysis WHERE session=? ORDER BY source",values:[session.uuidString])
        defer { sqlite3_finalize(row) }
        var result: [SavedVocalAnalysis] = []
        while sqlite3_step(row) == SQLITE_ROW { result.append(try decode(SavedVocalAnalysis.self,row)) }
        return result
    }
    private func savedVocalAnalysis(session: UUID, source: AudioSource) throws -> SavedVocalAnalysis? {
        let row=try SQLite.statement(in:db,"SELECT data FROM vocal_analysis WHERE session=? AND source=?",values:[session.uuidString,source.rawValue])
        defer { sqlite3_finalize(row) }
        return sqlite3_step(row)==SQLITE_ROW ? try decode(SavedVocalAnalysis.self,row):nil
    }
    public func saveVocalAnalysis(session: UUID, source: AudioSource, measurements: [VocalPoint]? = nil,
        emotions: VocalEmotionReport? = nil, sounds: VocalSoundReport? = nil, soundIdentifiers: [String]? = nil) throws {
        try Task.checkCancellation()
        guard try self.session(id: session) != nil else { throw LAIError.message("La sesión ya no existe.") }
        var value = try savedVocalAnalysis(session:session,source:source)
            ?? SavedVocalAnalysis(source:source,updated:Date())
        if let measurements { value.measurements = measurements }
        if var emotions {
            var previous: VocalEmotionPoint?
            value.distances = emotions.points.compactMap { point in
                defer { previous = point.embedding == nil ? nil : point }
                guard let previous, let a = previous.embedding, let b = point.embedding,
                      let similarity = VocalEmbeddingAnalysis.cosine(a,b) else { return nil }
                return VocalDistance(from:previous.start,to:point.start,distance:1-similarity)
            }
            emotions = VocalEmotionReport(points:emotions.points.map { point in var point=point; point.embedding=nil; return point },
                sampled:emotions.sampled,model:emotions.model,artifactIdentifier:emotions.artifactIdentifier)
            value.emotions = emotions
        }
        if let sounds { value.sounds=sounds; value.soundIdentifiers=soundIdentifiers }
        value.updated=Date()
        try SQLite.write(in:db,"INSERT OR REPLACE INTO vocal_analysis(session,source,updated,data) VALUES(?,?,?,?)",
            [session.uuidString,source.rawValue,String(value.updated.timeIntervalSince1970),try encode(value)])
    }
    public func analysisExportStamp(session: UUID) throws -> String {
        let row=try SQLite.statement(in:db,"""
            SELECT (SELECT version||':'||stamp||':'||data FROM transcript_sentiment WHERE session=?),
                   (SELECT COALESCE(MAX(rowid),0) FROM vocal_analysis WHERE session=?),
                   (SELECT COUNT(*) FROM live_vocal WHERE session=?),
                   (SELECT MAX(rowid) FROM live_vocal WHERE session=?)
            """,values:Array(repeating:session.uuidString,count:4))
        defer { sqlite3_finalize(row) }
        guard sqlite3_step(row) == SQLITE_ROW else { throw SQLite.failure(in:db) }
        let parts=(0..<4).map { sqlite3_column_text(row,Int32($0)).map{String(cString:$0)} ?? "" }
        let current=try sentimentStamp(session:session)
        return TranscriptReviewer.fingerprint(parts + [String(current.rows),String(current.lastRow),String(current.revision),current.speakers])
    }
}


extension SessionStore {
    func cachedSummaryCompaction(session:UUID,key:String) throws -> [Finding]? {
        let row=try SQLite.statement(in:db,"SELECT revision,data FROM summary_compactions WHERE session=? AND cache_key=?",values:[session.uuidString,key])
        defer { sqlite3_finalize(row) }
        guard sqlite3_step(row)==SQLITE_ROW,sqlite3_column_int64(row,0)==(try transcriptRevision(session:session)) else { return nil }
        let values=try decode([Finding].self,row,1)
        try SQLite.write(in:db,"UPDATE summary_compactions SET touched=? WHERE session=? AND cache_key=?",[String(Date().timeIntervalSince1970),session.uuidString,key])
        return values
    }
    func saveSummaryCompaction(_ values:[Finding],session:UUID,key:String) throws {
        try Task.checkCancellation()
        guard key.count==64,(1...2).contains(values.count),values.filter({$0.kind == .overview}).count==1 else { return }
        let data=try encode(values)
        guard data.utf8.count<=96*1024 else { return }
        try SQLite.transaction(in:db) {
            guard try self.session(id:session) != nil else { return }
            for value in values {
                guard (value.kind == .overview || value.kind == .topic),!value.evidence.isEmpty,
                      value.evidence.allSatisfy({ evidence in
                          guard let original=try? segmentByID(session:session,id:evidence.segmentID) else { return false }
                          return original.start==evidence.start && original.end==evidence.end && original.text.range(of:evidence.quote,options:.literal) != nil
                      }) else { return }
            }
            let revision=try transcriptRevision(session:session)
            try SQLite.write(in:db,"INSERT OR REPLACE INTO summary_compactions(session,cache_key,revision,touched,data) VALUES(?,?,?,?,?)",
                      [session.uuidString,key,String(revision),String(Date().timeIntervalSince1970),data])
            try SQLite.write(in:db,"DELETE FROM summary_compactions WHERE session=? AND cache_key NOT IN (SELECT cache_key FROM summary_compactions WHERE session=? ORDER BY touched DESC,rowid DESC LIMIT 16)",[session.uuidString,session.uuidString])
        }
    }
    public func clearSummaryCompactions(session:UUID) throws {
        try SQLite.write(in:db,"DELETE FROM summary_compactions WHERE session=?",[session.uuidString])
    }
    func summaryCompactionCount(session:UUID) throws -> Int {
        let row=try SQLite.statement(in:db,"SELECT count(*) FROM summary_compactions WHERE session=?",values:[session.uuidString])
        defer { sqlite3_finalize(row) };guard sqlite3_step(row)==SQLITE_ROW else { throw SQLite.failure(in:db) }
        return Int(sqlite3_column_int64(row,0))
    }
}


extension SessionStore {
    public func discourseProgress(session:UUID) throws -> DiscourseProgress {
        let record=try self.session(id:session)
        let state=try discourseState(session:session)
        let revision=try transcriptRevision(session:session)
        let stale=state.map { saved in record.map { saved.stamp != DiscourseAnalyzer.stamp(session:$0,revision:revision) } ?? true } ?? false
        let cursor=stale ? 0:state?.through ?? 0
        // Counts use the (session, seq) index; source text is never decoded here.
        // "Reviewed" includes rows intentionally skipped as duplicates or partials.
        let row=try SQLite.statement(in:db,"SELECT count(*),(SELECT count(*) FROM segments WHERE session=? AND seq<=?) FROM segments WHERE session=?",values:[session.uuidString,String(cursor),session.uuidString])
        defer { sqlite3_finalize(row) }
        guard sqlite3_step(row)==SQLITE_ROW else { throw SQLite.failure(in:db) }
        return .init(state:state,processed:Int(sqlite3_column_int64(row,1)),total:Int(sqlite3_column_int64(row,0)),needsRefresh:stale)
    }
}
