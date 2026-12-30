#pragma once
#include <sqlite3.h>
#include <zstd.h>
#include <memory>
#include <optional>
#include <limits>
// All lookup keys are exact board encodings. The clock and the prefix are
// intentionally absent from the lookup, and compulsory in the replay.
namespace ledger {
using namespace std;
inline string identity(const Position &p) {
    string key(34,0);
    for(int i=0;i<64;i+=2)
        key[i/2]=char(p.squares[i]|(p.squares[i+1]<<4));
    key[32]=char(p.side);key[33]=char(p.ep+1);
    return key;
}
struct Witness {
    string json;
    int sign;
    size_t nodes;
};
inline Witness replay(const string &key,string proof) {
    Replay r{proof,{}};
    auto s=follow(key,r);
    const int sign=r.check(s.board,s.clock)?1:-1;
    if(!r.json.empty())throw runtime_error("trailing proof");
    return {move(proof),sign,r.nodes};
}
struct Library {
    sqlite3 *db=nullptr;
    sqlite3_stmt *query=nullptr,*put=nullptr;
    size_t probes=0,hits=0,skipped=0,inserted=0,retained=0,recovered=0;
    size_t maxBytes=0;
    struct Reset {
        sqlite3_stmt *stmt;
        ~Reset(){sqlite3_reset(stmt);sqlite3_clear_bindings(stmt);}
    };
    Library(const Library&)=delete;
    void good(int c)const {
        if(c!=SQLITE_OK)throw runtime_error(sqlite3_errmsg(db));
    }
    void exec(const char *sql){ good(sqlite3_exec(db,sql,nullptr,nullptr,nullptr)); }
    void migrate() {
        // Existing rows are already a valid first witness. Move one to
        // immutable storage only when displaced, avoiding a full DB copy.
        // Keep the legacy upsert ABI. A single trigger covers both old
        // and new writers, including writes outside an explicit batch.
        sqlite3_stmt *s=nullptr;
        good(sqlite3_prepare_v2(db,"SELECT 1 FROM sqlite_master WHERE type='trigger' "
             "AND name='strategy_preserve_v1'",-1,&s,nullptr));
        int status=sqlite3_step(s);
        sqlite3_finalize(s);
        if(status==SQLITE_ROW)return;
        if(status!=SQLITE_DONE)throw runtime_error(sqlite3_errmsg(db));
        exec("BEGIN IMMEDIATE;"
             "CREATE TABLE IF NOT EXISTS strategy(board BLOB PRIMARY KEY,sign INTEGER NOT NULL,"
             "n INTEGER NOT NULL,source TEXT NOT NULL,proof BLOB NOT NULL) WITHOUT ROWID;"
             "CREATE TABLE IF NOT EXISTS strategy_history(board BLOB NOT NULL,sign INTEGER NOT NULL,"
             "n INTEGER NOT NULL,source TEXT NOT NULL,proof BLOB NOT NULL,"
             "PRIMARY KEY(board,source)) WITHOUT ROWID;"
             "CREATE TRIGGER IF NOT EXISTS strategy_preserve_v1 BEFORE INSERT ON strategy BEGIN "
             " SELECT RAISE(ABORT,'conflicting board outcome') FROM strategy "
             " WHERE board=NEW.board AND sign<>NEW.sign;"
             // The primary table keeps the shorter proof. Preserve the
             // other source even on a tie or an ignored longer insertion.
             " INSERT INTO strategy_history(board,sign,n,source,proof) "
             " SELECT board,sign,CASE WHEN n>NEW.n THEN n ELSE NEW.n END,"
             " CASE WHEN n>NEW.n THEN source ELSE NEW.source END,"
             " CASE WHEN n>NEW.n THEN proof ELSE NEW.proof END FROM strategy "
             " WHERE board=NEW.board AND (n>NEW.n OR source<>NEW.source) "
             " ON CONFLICT(board,source) DO NOTHING;"
             "END;COMMIT;");
    }
    explicit Library(const string &file) {
      try {
        good(sqlite3_open_v2(file.c_str(),&db,SQLITE_OPEN_READWRITE|SQLITE_OPEN_CREATE,nullptr));
        good(sqlite3_busy_timeout(db,45000));
        exec("PRAGMA journal_mode=WAL; PRAGMA synchronous=FULL; PRAGMA cache_size=-131072;");
        maxBytes=sqlite3_limit(db,SQLITE_LIMIT_LENGTH,-1);
        migrate();
        // One WAL snapshot. UNION ALL lets a safe primary hit stop
        // before any fallback lookup. Prefer the exact insertion history.
        good(sqlite3_prepare_v2(db,
            "SELECT sign,n,proof,0 FROM strategy WHERE board=?1 "
            "UNION ALL SELECT sign,n,proof,1 FROM strategy_history WHERE board=?1 AND source=?2 "
            "UNION ALL SELECT sign,n,proof,2 FROM strategy_history WHERE board=?1 AND source<>?2",
            -1,&query,nullptr));
        good(sqlite3_prepare_v2(db,
            "INSERT INTO strategy VALUES(?,?,?,?,?) ON CONFLICT(board) DO UPDATE SET "
            "n=excluded.n,source=excluded.source,proof=excluded.proof "
            "WHERE strategy.sign=excluded.sign AND strategy.n>excluded.n",-1,&put,nullptr));
      } catch(...) {
        sqlite3_finalize(put);sqlite3_finalize(query);sqlite3_close(db);
        throw;
      }
    }
    ~Library() {
        sqlite3_finalize(put);sqlite3_finalize(query);sqlite3_close(db);
    }
    void begin(){exec("BEGIN IMMEDIATE");}
    void commit(){exec("COMMIT");}
    optional<Witness> find(const string &k,const Position &b) {
        ++probes;
        auto key=identity(b);
        Reset reset{query};
        good(sqlite3_bind_blob(query,1,key.data(),key.size(),SQLITE_TRANSIENT));
        good(sqlite3_bind_text(query,2,k.c_str(),-1,SQLITE_TRANSIENT));
        int expected=0;
        for(;;) {
            int status=sqlite3_step(query);
            if(status==SQLITE_DONE)return {};
            if(status!=SQLITE_ROW)throw runtime_error(sqlite3_errmsg(db));
            int sign=sqlite3_column_int(query,0);
            if((sign!=1 && sign!=-1) || (expected && sign!=expected))
                throw runtime_error("conflicting board outcome");
            expected=sign;
            auto nodes=sqlite3_column_int64(query,1);
            const auto data=sqlite3_column_blob(query,2);
            size_t len=sqlite3_column_bytes(query,2);
            if(!data || !len || nodes<1)throw runtime_error("invalid ledger entry");
            auto size=ZSTD_getFrameContentSize(data,len);
            if(!size || size>maxBytes)throw runtime_error("invalid or oversized ledger frame");
            string proof(size,0);
            auto count=ZSTD_decompress(proof.data(),proof.size(),data,len);
            if(count!=size)throw runtime_error("damaged ledger entry");
            optional<Witness> w;
            try { w=replay(k,move(proof)); }
            catch(const runtime_error &e) {
                string msg=e.what();
                if(msg.find("repetition")==msg.npos && msg.find("draw")==msg.npos &&
                    msg.find("too deep")==msg.npos && msg.find("clock")==msg.npos)throw;
                ++skipped;continue;
            }
            if(w->sign!=sign || w->nodes!=size_t(nodes))throw runtime_error("ledger replay mismatch");
            if(sqlite3_column_int(query,3))++recovered;
            ++hits;return w;
        }
    }
    // Called only after full-history replay. Handle large witnesses up to
    // the connection's configured length limit. Larger writes fail the batch.
    void save(const string& k,const Position &b,int sign,size_t n,string_view proof) {
        if((sign!=1 && sign!=-1) || !n || n>size_t(numeric_limits<sqlite3_int64>::max()) ||
           proof.empty())throw runtime_error("invalid ledger metadata");
        if(proof.size()>maxBytes)
            throw runtime_error("strategy exceeds SQLite length limit: "+k);
        auto key=identity(b);
        string buf(ZSTD_compressBound(proof.size()),0);
        size_t z=ZSTD_compress(buf.data(),buf.size(),proof.data(),proof.size(),1);
        if(ZSTD_isError(z))throw runtime_error("ledger compression failed");
        if(z>maxBytes)throw runtime_error("compressed strategy exceeds SQLite length limit: "+k);
        Reset reset{put};
        good(sqlite3_bind_blob(put,1,key.data(),key.size(),SQLITE_TRANSIENT));
        good(sqlite3_bind_int(put,2,sign));
        good(sqlite3_bind_int64(put,3,n));
        good(sqlite3_bind_text(put,4,k.c_str(),-1,SQLITE_TRANSIENT));
        good(sqlite3_bind_blob(put,5,buf.data(),int(z),SQLITE_STATIC));
        auto before=sqlite3_total_changes64(db);
        if(sqlite3_step(put)!=SQLITE_DONE)throw runtime_error(sqlite3_errmsg(db));
        inserted+=sqlite3_changes(db);
        retained+=sqlite3_total_changes64(db)-before-sqlite3_changes(db);
    }
};
}
