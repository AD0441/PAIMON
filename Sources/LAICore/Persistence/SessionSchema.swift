enum SessionSchema {
    static let sql="""
    PRAGMA journal_mode=WAL; PRAGMA foreign_keys=ON; PRAGMA secure_delete=ON;
    CREATE TABLE IF NOT EXISTS sessions(id TEXT PRIMARY KEY, created REAL NOT NULL, data TEXT NOT NULL);
    CREATE TABLE IF NOT EXISTS session_deletion_journal(seq INTEGER PRIMARY KEY AUTOINCREMENT,session TEXT NOT NULL UNIQUE,purged INTEGER NOT NULL DEFAULT 0 CHECK(purged IN(0,1)));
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
    PRAGMA user_version=7;
    """
}
