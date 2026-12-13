import CSQLite
import Foundation

/// Synchronous primitives for an exclusively owned connection. Callers keep
/// transaction bodies on the owning actor (or inside its synchronous initializer).
enum SQLite {
    static func failure(in db:OpaquePointer) -> LAIError {
        .message("SQLite: \(String(cString:sqlite3_errmsg(db)))")
    }

    static func statement(in db:OpaquePointer,_ sql:String,values:[String]=[]) throws -> OpaquePointer {
        var prepared:OpaquePointer?
        guard sqlite3_prepare_v2(db,sql,-1,&prepared,nil)==SQLITE_OK,let prepared else { throw failure(in:db) }
        for (index,value) in values.enumerated() {
            let status=value.withCString {
                sqlite3_bind_text(prepared,Int32(index+1),$0,-1,unsafeBitCast(-1,to:sqlite3_destructor_type.self))
            }
            guard status==SQLITE_OK else { sqlite3_finalize(prepared);throw failure(in:db) }
        }
        return prepared
    }

    static func write(in db:OpaquePointer,_ sql:String,_ values:[String]=[]) throws {
        let prepared=try statement(in:db,sql,values:values)
        defer { sqlite3_finalize(prepared) }
        guard sqlite3_step(prepared)==SQLITE_DONE else { throw failure(in:db) }
    }

    static func transaction<T>(in db:OpaquePointer,_ operation:() throws -> T) throws -> T {
        try write(in:db,"BEGIN IMMEDIATE")
        do {
            let value=try operation()
            try write(in:db,"COMMIT")
            return value
        } catch {
            try? write(in:db,"ROLLBACK")
            throw error
        }
    }
}
