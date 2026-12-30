// Search the union of several immutable proof libraries. Board matches
// suggest a strategy. A complete replay from the requested prefix is the
// only way to emit a result. No dynamic search state enters the libraries.
#define ANTICHESS_COMBINE_LIBRARY
#include "../../combine/combine.cpp"
#include "../book.hpp"
#include <array>
#include <chrono>
#include <cstring>
#include <unordered_map>
using namespace std;
namespace {
using Key=array<char,34>;
Key pack(const Position& b){
    Key key;
    for(int i=0;i<64;i+=2)key[i/2]=char(b.squares[i]|(b.squares[i+1]<<4));
    key[32]=char(b.side);key[33]=char(b.ep+1);
    return key;
}
struct Hash {
    size_t operator()(const Key& key)const noexcept{
        return hash<string_view>{}({key.data(),key.size()});
    }
};
struct Hint { int sign,db; size_t nodes; };
using Table=unordered_map<Key,Hint,Hash>;
struct Reader {
    sqlite3 *db=nullptr;
    sqlite3_stmt *get=nullptr;
    ~Reader(){sqlite3_finalize(get);sqlite3_close(db);}
    void load(const char *path,int id,Table& map){
        if(sqlite3_open_v2(path,&db,SQLITE_OPEN_READONLY,nullptr)!=SQLITE_OK)
            throw runtime_error("open snapshot");
        // Keep metadata and referenced blobs in a single consistent snapshot
        // even if the local controller is simultaneously shortening proofs.
        sqlite3_busy_timeout(db,10000);
        if(sqlite3_exec(db,"BEGIN",nullptr,nullptr,nullptr)!=SQLITE_OK)
            throw runtime_error("read transaction");
        sqlite3_stmt *s=nullptr;
        if(sqlite3_prepare_v2(db,"SELECT board,sign,n FROM strategy",-1,&s,nullptr)!=SQLITE_OK)
            throw runtime_error("read metadata");
        int rc;
        while((rc=sqlite3_step(s))==SQLITE_ROW){
            if(sqlite3_column_bytes(s,0)!=34)throw runtime_error("board encoding");
            Key key;memcpy(key.data(),sqlite3_column_blob(s,0),key.size());
            int sign=sqlite3_column_int(s,1);
            auto n=sqlite3_column_int64(s,2);
            if((sign!=1&&sign!=-1)||n<1)throw runtime_error("metadata");
            Hint h{sign,id,size_t(n)};
            auto [it,added]=map.try_emplace(key,h);
            if(it->second.sign!=sign)throw runtime_error("conflicting libraries");
            if(!added && it->second.nodes>h.nodes)it->second=h;
        }
        if(sqlite3_finalize(s)!=SQLITE_OK||rc!=SQLITE_DONE ||
           sqlite3_prepare_v2(db,"SELECT proof FROM strategy WHERE board=?",-1,&get,nullptr)!=SQLITE_OK)
            throw runtime_error("snapshot query");
    }
    string retrieve(const Key& k){
        ledger::Library::Reset guard{get};
        if(sqlite3_bind_blob(get,1,k.data(),k.size(),SQLITE_TRANSIENT)!=SQLITE_OK ||
           sqlite3_step(get)!=SQLITE_ROW)throw runtime_error("missing strategy");
        auto data=sqlite3_column_blob(get,0);
        int n=sqlite3_column_bytes(get,0);
        auto size=ZSTD_getFrameContentSize(data,n);
        if(!size || size>256u*1024*1024)throw runtime_error("strategy size");
        string json(size,0);
        if(ZSTD_decompress(json.data(),size,data,n)!=size)throw runtime_error("bad frame");
        return json;
    }
};
struct Plan {
    int sign=0,src=-1;
    size_t nodes=0;
    vector<pair<Move,Plan>> edges;
};
struct Search {
    Table table;
    Reader readers[4];
    uint64_t visits=0,hits=0;
    // Exhaust alternatives in the requested horizon. A missing child
    // prevents a loss. A single losing child suffices for a win.
    Plan scan(const Position& b,unsigned left,int need){
        ++visits;
        auto it=table.find(pack(b));
        if(it!=table.end()){
            ++hits;
            auto h=it->second;
            return {h.sign,h.db,h.nodes,{}};
        }
        if(!left)return {};
        auto moves=legal(b);
        bool opp=false;
        for(auto pc:b.squares)if(pc && color(pc)!=b.side)opp=true;
        if(!opp||!moves.count)return {opp?1:-1,-1,1,{}};
        Plan result{-1,-1,1,{}};
        for(int j=0;j<moves.count;++j){
            auto m=moves.items[j];
            auto p=scan(play(b,m),left-1,-need);
            // Look for a specific outcome. While testing a loss, one
            // unknown child already prevents a proof, so stop this test.
            // While testing a win, only a proven child loss can help.
            if(need<0 && p.sign!=1)return {};
            if(need>0 && p.sign!=-1)continue;
            if(p.sign<0){
                result.edges.clear();
                result.nodes=p.nodes+1;
                result.sign=1;
                result.edges.emplace_back(m,move(p));return result;
            }
            if(!p.sign)result.sign=0;
            if(result.sign){
                result.nodes+=p.nodes;
                result.edges.emplace_back(m,move(p));
            }
        }
        if(need>0 || !result.sign)return {};
        return result;
    }
    Proof rebuild(const string& k,const Plan& plan){
        Replay history{{},{}};
        auto b=follow(k,history).board;
        if(plan.src>=0)return verify(k,readers[plan.src].retrieve(pack(b)));
        Store cuts;
        for(auto& [m,p]:plan.edges){
            auto child=k+Replay::uci(m);
            retain(cuts,child,rebuild(child,p));
        }
        auto proof=compose(k,cuts);
        if(!proof)throw runtime_error("incomplete composition");
        return move(*proof);
    }
    void run(const string& k,unsigned depth){
        Replay history{{},{}};
        auto pos=follow(k,history);
        hits=visits=0;
        auto start=chrono::steady_clock::now();
        bool exhaustive=getenv("LINK_FULL")!=nullptr;
        auto p=scan(pos.board,depth,exhaustive?0:1);
        if(!exhaustive && !p.sign)p=scan(pos.board,depth,-1);
        bool rejected=false;
        if(p.sign) {
            optional<Proof> proof;
            try{proof=rebuild(k,p);}
            catch(const runtime_error& e){
                string msg=e.what();
                if(msg.find("repetition")==string::npos && msg.find("draw")==string::npos &&
                   msg.find("repeated")==string::npos && msg.find("depth")==string::npos && msg.find("deep")==string::npos)throw;
                rejected=true;
            }
            if(proof){
                if(proof->nodes!=p.nodes || (proof->win?1:-1)!=p.sign)throw runtime_error("replay disagreement");
                cout<<k<<'\t'<<proof->json<<'\n';
            }
        }
        auto us=chrono::duration_cast<chrono::microseconds>(chrono::steady_clock::now()-start).count();
        cerr<<k<<'\t'<<depth<<'\t'<<visits<<'\t'<<hits<<'\t'<<us<<'\t'<<(rejected?0:p.sign)
            <<'\t'<<(rejected?0:p.nodes)<<'\t'<<rejected<<'\t'<<p.src<<'\n';
    }
};
}
#ifndef ANTICHESS_LINK_LIBRARY
int main(int argc,char** argv)try{
    if(argc<3||argc>6)throw runtime_error("usage: link DEPTH DB [DB...]");
    unsigned depth=stoul(argv[1]);
    if(depth>8)throw runtime_error("depth");
    Search s;
    s.table.reserve(1600000);
    for(int i=2;i<argc;i++)s.readers[i-2].load(argv[i],i-2,s.table);
    string k;
    set<string> seen;
    while(cin>>k){
        if(!seen.insert(k).second)throw runtime_error("duplicate key");
        s.run(k,depth);
    }
    if(!cin.eof()||seen.empty()||!cout.flush()||!cerr.flush())throw runtime_error("I/O");
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}

#endif
