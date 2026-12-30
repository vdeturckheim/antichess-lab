// Adapt a strategy from a sibling variation. The suffix proposes moves only.
// Replay from the initial position is compulsory for every donor and target.
#define ANTICHESS_COMBINE_LIBRARY
#include "bench/deterministic/combine/combine.cpp"
#include "bench/deterministic/week/book.hpp"
#include <unordered_set>
#include <unordered_map>
using namespace std;
namespace {
struct Snapshot {
    sqlite3* db=nullptr;
    explicit Snapshot(const char* path){
        if(sqlite3_open_v2(path,&db,SQLITE_OPEN_READONLY,nullptr)!=SQLITE_OK)
            throw runtime_error("snapshot open");
        if(sqlite3_exec(db,"BEGIN",nullptr,nullptr,nullptr)!=SQLITE_OK) throw runtime_error("snapshot begin");
    }
    ~Snapshot(){sqlite3_close(db);}
    template<class Func> void scan(const char* sql,Func fn){
        sqlite3_stmt* st=nullptr;
        if(sqlite3_prepare_v2(db,sql,-1,&st,nullptr)!=SQLITE_OK)throw runtime_error("prepare");
        int rc;
        while((rc=sqlite3_step(st))==SQLITE_ROW)fn(st);
        if(sqlite3_finalize(st)!=SQLITE_OK||rc!=SQLITE_DONE)throw runtime_error("snapshot scan");
    }
};
string unpack(sqlite3_stmt* s){
    auto data=sqlite3_column_blob(s,3);
    auto len=sqlite3_column_bytes(s,3);
    if(!data||len<=0) throw runtime_error("invalid frame");
    auto bytes=ZSTD_getFrameContentSize(data,len);
    if(!bytes||bytes>256*1024*1024)throw runtime_error("invalid frame size");
    string text(bytes,0);
    if(ZSTD_decompress(text.data(),bytes,data,len)!=bytes)throw runtime_error("decompression");
    return text;
}
#include "adapt.hpp"
struct Search {
    bool adapt=getenv("RETARGET")!=nullptr;
    unique_ptr<Sketch> outline;
    size_t repaired=0;
    vector<string> roots;
    unordered_set<string> known;
    map<string,Proof> donors;
    map<string,pair<string,Proof>> winners;
    size_t trials=0,invalid=0,duplicate=0,incompatible=0,success=0;
    explicit Search(const char* seeds){
        ifstream f(seeds);
        string k;
        while(f>>k){
            Replay r{{},{}};
            follow(k,r);
            for(auto& other:roots)if(k.starts_with(other)||other.starts_with(k))
                throw runtime_error("overlapping prefixes");
            roots.push_back(k);
        }
        if(!f.eof()||roots.size()<2)throw runtime_error("expected several roots");
    }
    size_t match(string_view k)const{
        for(size_t i=0;i<roots.size();++i)if(k.starts_with(roots[i]))return i;
        return roots.size();
    }
    void read(const char* file){
        Snapshot d(file);
        d.scan("SELECT board FROM strategy",[&](auto* st){
            if(sqlite3_column_bytes(st,0)!=34)throw runtime_error("key size");
            known.emplace(static_cast<const char*>(sqlite3_column_blob(st,0)),34);
        });
        auto add=[&](sqlite3_stmt* st){
            const char* ptr=reinterpret_cast<const char*>(sqlite3_column_text(st,0));
            if(!ptr)throw runtime_error("missing source");
            string_view k(ptr,sqlite3_column_bytes(st,0));
            if(match(k)==roots.size())return;
            string key(k);
            size_t nodes=sqlite3_column_int64(st,2);
            int sign=sqlite3_column_int(st,1);
            auto it=donors.find(key);
            if(it!=donors.end()&&it->second.nodes<=nodes)return;
            auto p=verify(key,unpack(st));
            if(p.nodes!=nodes||(p.win?1:-1)!=sign)throw runtime_error("invalid donor");
            retain(donors,key,move(p));
        };
        d.scan("SELECT source,sign,n,proof FROM strategy",add);
        d.scan("SELECT source,sign,n,proof FROM strategy_history",add);
    }
    void try_one(const string& key,const string& src,const Proof& p){
        ++trials;
        Replay target{p.json,{}};
        Start position;
        try{position=follow(key,target);}
        catch(const runtime_error&){++invalid;return;}
        auto id=ledger::identity(position.board);
        if(known.contains(id)){++duplicate;return;}
        const Proof* winner=&p;
        optional<Proof> fixed;
        try{
            bool result=target.check(position.board,position.clock);
            if(!target.json.empty()||result!=p.win||target.nodes!=p.nodes)throw runtime_error("result");
        }catch(const runtime_error&){
            ++incompatible;
            if(!adapt)return;
            if(!outline)outline=make_unique<Sketch>(p);
            if(!outline->tryTarget(position.board))return;
            try{fixed=verify(key,outline->output);}
            catch(const runtime_error&){return;}
            if(fixed->win!=p.win)throw runtime_error("wrong adapted sign");
            winner=&*fixed;
            ++repaired;
        }
        ++success;
        auto it=winners.find(key);
        if(it!=winners.end()){
            if(it->second.second.win!=p.win)throw runtime_error("conflict");
            if(it->second.second.nodes<=winner->nodes)return;
        }
        winners[key]={src,*winner};
    }
    void run(){
        cerr<<"known "<<known.size()<<" donors "<<donors.size()<<'\n';
        for(auto& [source,p]:donors){
            outline.reset();
            auto i=match(source);
            auto suffix=source.substr(roots[i].size());
            for(size_t j=0;j<roots.size();++j)if(j!=i)
                try_one(roots[j]+suffix,source,p);
        }
        cerr<<"trials "<<trials<<" illegal "<<invalid<<" known "<<duplicate<<" incompatible "<<incompatible
            <<" repaired "<<repaired<<" success "<<success<<" distinct "<<winners.size()<<'\n';
        for(auto& [key,item]:winners){
            const auto& [src,p]=item;
            cout<<key<<'\t'<<p.json<<'\n';
            cerr<<key<<'\t'<<src<<'\t'<<(p.win?1:-1)<<'\t'<<p.nodes<<'\n';
        }
    }
};
}
#ifndef PARALLEL_CROSS_LIBRARY
int main(int argc,char** argv)try{
    if(argc<3)throw runtime_error("usage: cross PREFIXES DB...");
    Search search(argv[1]);
    for(int i=2;i<argc;++i)search.read(argv[i]);
    search.run();
    if(!cout.flush()||!cerr.flush())throw runtime_error("output");
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
#endif
