#pragma once
// Lossy scheduling state only. No field in this database represents an
// outcome or authorizes pruning a legal child from a strategy.
#include <sqlite3.h>
#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <iostream>
#include <sstream>
#include <stdexcept>
#include <string>
#include <unordered_map>

namespace continuation {
struct Hint {
    unsigned pn, dn, work, cap, offered;
};
struct Route {
    double pn, dn;
    unsigned visits;
};
inline bool descend(const Hint &h, unsigned budget) {
    // Give every larger operating point one chance. A failed escalation
    // can finish below the requested cap if its first scout filters it.
    return budget <= std::max(h.cap, h.offered);
}
class Checkpoint {
    sqlite3* db = nullptr;
    sqlite3_stmt *find = nullptr, *save = nullptr;
    std::unordered_map<std::string,Route> prior;
    std::unordered_map<std::string,std::string> pending;
    unsigned ceiling = 0;
    size_t restored = 0, deferred = 0, retried = 0, written = 0;
    void check(int rc) const {
        if(rc != SQLITE_OK) throw std::runtime_error(sqlite3_errmsg(db));
    }
    void exec(const char* sql) { check(sqlite3_exec(db,sql,nullptr,nullptr,nullptr)); }
    sqlite3_stmt* prepare(const char* sql) {
        sqlite3_stmt* stmt = nullptr;
        check(sqlite3_prepare_v2(db,sql,-1,&stmt,nullptr));
        return stmt;
    }
    int integer(const char* sql) {
        auto *s=prepare(sql);
        if(sqlite3_step(s)!=SQLITE_ROW)throw std::runtime_error("resume header");
        int v=sqlite3_column_int(s,0);
        check(sqlite3_finalize(s));
        return v;
    }
public:
    Checkpoint() = default;
    Checkpoint(const Checkpoint&)=delete;
    ~Checkpoint() {
        sqlite3_finalize(find);
        sqlite3_finalize(save);
        if(db)sqlite3_close_v2(db);
    }
    void open() {
        const auto *path=std::getenv("RESUME_DB");
        if(!path || !*path)return;
        std::string limits=std::getenv("BUDGETS")?std::getenv("BUDGETS"):"64000";
        std::istringstream in(limits);
        for(std::string item;std::getline(in,item,',');) {
            size_t pos;
            auto cap=std::stoul(item,&pos);
            if(pos!=item.size() || cap<=ceiling || cap>1800000000)
                throw std::runtime_error("invalid resume budget");
            ceiling=cap;
        }
        if(!ceiling)throw std::runtime_error("empty resume budget");
        check(sqlite3_open_v2(path,&db,SQLITE_OPEN_READWRITE|SQLITE_OPEN_CREATE,nullptr));
        // Refuse an accidental pointer to the proof library or any other DB.
        int tag=integer("PRAGMA application_id");
        if(tag!=1297040965 && (tag || integer("SELECT count(*) FROM sqlite_master")))
            throw std::runtime_error("expected dedicated continuation database");
        exec("PRAGMA synchronous=FULL;PRAGMA cache_size=-131072;BEGIN IMMEDIATE;");
        if(!tag) {
            exec("PRAGMA application_id=1297040965;"
                 "CREATE TABLE misses(board BLOB PRIMARY KEY,pn INTEGER,dn INTEGER,"
                 "effort INTEGER,cap INTEGER,offered INTEGER) WITHOUT ROWID;"
                 "CREATE TABLE frontier(path TEXT PRIMARY KEY,pn REAL,dn REAL,"
                 "visits INTEGER) WITHOUT ROWID;");
        }
        auto* s=prepare("SELECT path,pn,dn,visits FROM frontier");
        int rc;
        while((rc=sqlite3_step(s))==SQLITE_ROW) {
            auto* pathText=sqlite3_column_text(s,0);
            if(!pathText || sqlite3_column_bytes(s,0)>2049 || prior.size()>=100000)
                throw std::runtime_error("invalid resume route");
            Route r{sqlite3_column_double(s,1),sqlite3_column_double(s,2),
                    unsigned(sqlite3_column_int(s,3))};
            if(!(r.pn>0 && r.pn<=1e40 && r.dn>0 && r.dn<=1e40 && r.visits<=1000000))
                throw std::runtime_error("invalid route cost");
            prior.emplace(reinterpret_cast<const char*>(pathText),r);
        }
        if(rc!=SQLITE_DONE)throw std::runtime_error(sqlite3_errmsg(db));
        check(sqlite3_finalize(s));
        find=prepare("SELECT pn,dn,effort,cap,offered FROM misses WHERE board=?1");
        save=prepare("INSERT INTO misses VALUES(?1,?2,?3,?4,?5,?6) "
                     "ON CONFLICT(board) DO UPDATE SET "
                     "pn=CASE WHEN excluded.cap>=cap THEN excluded.pn ELSE pn END,"
                     "dn=CASE WHEN excluded.cap>=cap THEN excluded.dn ELSE dn END,"
                     "effort=CASE WHEN excluded.cap>=cap THEN excluded.effort ELSE effort END,"
                     "cap=max(cap,excluded.cap),offered=max(offered,excluded.offered)");
    }
    template<class Node> void restore(Node& n) {
        if(!db || n.sign)return;
        auto it=prior.find(n.key);
        if(it==prior.end())return;
        // Recreate legal moves lazily via Search::expand. Busy flags,
        // blocked histories, proof statuses and child counts never persist.
        n.tested=true;
        n.visits=it->second.visits/2;
        n.pn=it->second.pn;
        n.dn=it->second.dn;
        ++restored;
    }
    void startBatch() { pending.clear(); }
    template<class Node> bool reuse(Node& n,const std::string& board) {
        if(!db)return false;
        check(sqlite3_bind_blob(find,1,board.data(),int(board.size()),SQLITE_TRANSIENT));
        int rc=sqlite3_step(find);
        if(rc==SQLITE_ROW) {
            auto col=[&](int i){return unsigned(sqlite3_column_int(find,i));};
            Hint h{col(0),col(1),col(2),col(3),col(4)};
            check(sqlite3_reset(find));
            if(!h.pn || !h.dn || !h.cap || h.cap>h.offered || h.offered>1800000000)
                throw std::runtime_error("invalid prior probe");
            if(descend(h,ceiling)) {
                n.estimate(h.pn,h.dn,h.work);
                ++deferred;
                return true;
            }
            ++retried;
        } else if(rc==SQLITE_DONE)check(sqlite3_reset(find));
        else throw std::runtime_error(sqlite3_errmsg(db));
        pending.emplace(n.key,board);
        return false;
    }
    void remember(const std::string& key,unsigned p,unsigned d,unsigned effort,unsigned cap) {
        if(!db || !p || !d || !cap)return;
        seed(pending.at(key),p,d,effort,cap,ceiling);
    }
    void seed(const std::string& board,unsigned p,unsigned d,unsigned effort,unsigned cap,unsigned offered) {
        if(!db || board.size()!=34 || !p || !d || !cap || cap>offered || offered>1800000000)
            throw std::runtime_error("invalid historical probe");
        check(sqlite3_bind_blob(save,1,board.data(),int(board.size()),SQLITE_TRANSIENT));
        check(sqlite3_bind_int(save,2,p));check(sqlite3_bind_int(save,3,d));
        check(sqlite3_bind_int(save,4,effort));check(sqlite3_bind_int(save,5,cap));
        check(sqlite3_bind_int(save,6,offered));
        if(sqlite3_step(save)!=SQLITE_DONE)throw std::runtime_error(sqlite3_errmsg(db));
        check(sqlite3_reset(save));
        ++written;
    }
    void commitSeed() {exec("COMMIT");}
    template<class Nodes> void finish(const Nodes& nodes) {
        if(!db)return;
        exec("DELETE FROM frontier");
        // A nested plan can revisit the same exact history from two roots.
        // Preserve the estimate with more visits. No outcomes are restored.
        auto* s=prepare("INSERT INTO frontier VALUES(?,?,?,?) "
                        "ON CONFLICT(path) DO UPDATE SET "
                        "pn=excluded.pn,dn=excluded.dn,visits=excluded.visits "
                        "WHERE excluded.visits>visits");
        unsigned saved=0;
        for(const auto& n:nodes) {
            if(n.sign || n.blocked || !n.count || !n.visits ||
               !(n.pn>0 && n.pn<=1e40 && n.dn>0 && n.dn<=1e40))continue;
            check(sqlite3_bind_text(s,1,n.key.data(),int(n.key.size()),SQLITE_TRANSIENT));
            check(sqlite3_bind_double(s,2,n.pn));check(sqlite3_bind_double(s,3,n.dn));
            check(sqlite3_bind_int(s,4,std::min(1000000u,n.visits)));
            if(sqlite3_step(s)!=SQLITE_DONE)throw std::runtime_error(sqlite3_errmsg(db));
            check(sqlite3_reset(s));
            if(++saved>=100000)break;
        }
        check(sqlite3_finalize(s));
        exec("COMMIT");
        std::cerr<<"resume prior="<<prior.size()<<" restored="<<restored
                 <<" deferred="<<deferred<<" higher_budget="<<retried
                 <<" recorded="<<written<<" frontier="<<saved<<'\n';
    }
};
inline Checkpoint state;
}
