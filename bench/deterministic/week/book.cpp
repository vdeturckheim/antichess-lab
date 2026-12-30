// Independently replayed strategies only. Reads full key<TAB>JSON, or a
// list of target histories for probing. The database is a rebuildable index.
#define ANTICHESS_COMBINE_LIBRARY
#include "../combine/combine.cpp"
#include "book.hpp"
using namespace std;
int main(int argc,char **argv)try {
    if(argc!=3)throw runtime_error("book FILE add|probe|check");
    ledger::Library db(argv[1]);
    string command=argv[2],line;
    if(command=="check") {
        sqlite3_stmt *s=nullptr;
        db.good(sqlite3_prepare_v2(db.db,"PRAGMA quick_check",-1,&s,nullptr));
        bool ok=sqlite3_step(s)==SQLITE_ROW && string((const char*)sqlite3_column_text(s,0))=="ok";
        sqlite3_finalize(s);
        if(!ok)throw runtime_error("index damaged");
        db.good(sqlite3_prepare_v2(db.db,
            "SELECT 1 FROM strategy_history h LEFT JOIN strategy s USING(board) "
            "WHERE s.board IS NULL OR h.sign<>s.sign LIMIT 1",-1,&s,nullptr));
        ok=sqlite3_step(s)==SQLITE_DONE;
        sqlite3_finalize(s);
        if(!ok)throw runtime_error("orphaned or conflicting history witness");
        return 0;
    }
    if(command!="add" && command!="probe")throw runtime_error("invalid command");
    bool add=command=="add";
    if(add)db.begin();
    size_t rows=0;
    while(getline(cin,line)) {
        auto t=line.find('\t');
        auto key=line.substr(0,t);
        Replay history{{},{}};
        auto s=follow(key,history);
        if(add){
            if(t==string::npos)throw runtime_error("missing proof");
            string_view data(line);data.remove_prefix(t+1);
            history.json=data;
            int sign=history.check(s.board,s.clock)?1:-1;
            if(!history.json.empty())throw runtime_error("trailing data");
            db.save(key,s.board,sign,history.nodes,data);
        } else if(auto hit=db.find(key,s.board)){
            cout<<key<<'\t'<<hit->json<<'\n';
        } else if(auto terminal=compose(key,{})){
            cout<<key<<'\t'<<terminal->json<<'\n';
        }
        ++rows;
    }
    if(!cin.eof() || !cout.flush())throw runtime_error("I/O error");
    if(add)db.commit();
    cerr<<"rows "<<rows<<" inserted "<<db.inserted<<" hits "<<db.hits<<" unsafe "<<db.skipped
        <<" retained "<<db.retained<<" recovered "<<db.recovered<<'\n';
}catch(const exception &e){cerr<<e.what()<<'\n';return 2;}
