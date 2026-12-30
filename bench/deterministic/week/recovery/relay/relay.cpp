// Project active gaps onto exact boards. A projected hit is only a candidate.
// Source and destination both replay from the initial position.
#define ANTICHESS_COMBINE_LIBRARY
#define REPLAY_SUBTREE
#include "../../../combine/combine.cpp"
#include "../../book.hpp"
#include <unordered_map>
using namespace std;

namespace {
constexpr size_t width = 34;
constexpr size_t maxTree = 4u<<20;
constexpr size_t maxBytes = 512u<<20;
struct Scan {
    sqlite3 *db = nullptr;
    sqlite3_stmt *s = nullptr;
    Scan(const char *file, const char *query) {
        if (sqlite3_open_v2(file, &db, SQLITE_OPEN_READONLY, nullptr) ||
            sqlite3_busy_timeout(db, 15000) ||
            sqlite3_prepare_v2(db, query, -1, &s, nullptr))
            throw runtime_error("cannot read source");
    }
    ~Scan(){ sqlite3_finalize(s); sqlite3_close(db); }
    bool next(){
        int rc = sqlite3_step(s);
        if(rc == SQLITE_ROW) return true;
        if(rc != SQLITE_DONE) throw runtime_error(sqlite3_errmsg(db));
        return false;
    }
    string_view value(int i){
        auto p = static_cast<const char*>(sqlite3_column_blob(s,i));
        if(!p) throw runtime_error("missing field");
        return {p, size_t(sqlite3_column_bytes(s,i))};
    }
};

struct Sample { char kind = 0; string proof; };
unordered_map<string,Sample> indexByBoard;
size_t held=0, limited=0, interiors=0, visited=0;
const char *origin=nullptr;
void offer(Sample &s, char kind, string_view proof){
    if(!s.proof.empty() && (s.proof.size()<proof.size() ||
       (s.proof.size()==proof.size() && s.proof<=proof))) return;
    auto next=held-s.proof.size()+proof.size();
    if(next>maxBytes){++limited;return;}
    held=next;
    s.kind=kind;
    s.proof=proof;
}
void collect(const Position &p, string_view proof, bool){
    // A root replayed after an opening history already has a nonempty path.
    if(proof.size()<=32 || proof.size()>maxTree) return;
    auto it=indexByBoard.find(ledger::identity(p));
    if(it==indexByBoard.end()) return;
    char kind=proof.data()==origin?'R':'I';
    interiors+=kind=='I';
    offer(it->second,kind,proof);
}
void mine(const char *file){
    Scan rows(file,"SELECT board,source,sign,n,proof FROM strategy ORDER BY board");
    size_t count=0;
    string json;
    while(rows.next()){
        auto data=rows.value(4);
        auto size=ZSTD_getFrameContentSize(data.data(),data.size());
        if(!size || size>(512u<<20)) throw runtime_error("invalid source size");
        json.resize(size);
        if(ZSTD_decompress(json.data(),size,data.data(),data.size())!=size)
            throw runtime_error("bad source frame");
        Replay r{json,{}};
        auto start=follow(rows.value(1),r);
        if(ledger::identity(start.board)!=rows.value(0)) throw runtime_error("bad source key");
        origin=json.data();
        r.visitSubtree=collect;
        int sign=r.check(start.board,start.clock)?1:-1;
        if(!r.json.empty() || sign!=sqlite3_column_int(rows.s,2) ||
           sqlite3_int64(r.nodes)!=sqlite3_column_int64(rows.s,3))
            throw runtime_error("bad source proof");
        ++count;
        visited+=r.nodes;
    }
    size_t hits=0,inner=0;
    for(auto &[key,s]:indexByBoard) if(s.kind){
        cout<<key<<s.kind<<s.proof<<'\n'; ++hits; inner+=s.kind=='I';
    }
    cerr<<"scan\t"<<count<<'\t'<<visited<<'\t'<<indexByBoard.size()<<'\t'
        <<hits<<'\t'<<inner<<'\t'<<interiors<<'\t'<<held<<'\t'<<limited<<'\n';
}
string parent(string k){
    if(k.size()<5) throw runtime_error("missing parent");
    k.resize(k.size()-((k.back()>='1' && k.back()<='8')?4:5));
    return k;
}
struct Paths {
    set<string> ancestors, gaps, roots;
    explicit Paths(const char *file){
        ifstream in(file);
        if(!in)throw runtime_error("missing requests");
        string line;
        while(getline(in,line)){
            auto t=line.find('\t');
            if(!t || t==line.npos)throw runtime_error("expected root and gap");
            auto root=line.substr(0,t), k=line.substr(t+1);
            if(!k.starts_with(root)) throw runtime_error("misrouted gap");
            roots.insert(root);
            gaps.insert(k);
            for(;;k=parent(k)){
                if(k.size()<root.size())throw runtime_error("invalid prefix");
                ancestors.insert(k);
                if(k==root)break;
            }
        }
        if(!in.eof() || in.bad())throw runtime_error("request read failed");
    }
    template<class F> void each(F visit) const {
        for(auto &k:ancestors){
            Replay r{{},{}};
            auto b=follow(k,r).board;
            visit(k,b);
            auto moves=legal(b);
            bool opponent=false;
            for(auto pc:b.squares)if(pc && color(pc)!=b.side)opponent=true;
            if(!opponent)continue;
            for(int j=0;j<moves.count;++j){
                auto m=moves.items[j];
                auto child=k+Replay::uci(m);
                if(!ancestors.contains(child))visit(child,play(b,m));
            }
        }
    }
};
void request(const char *file, const Paths &paths){
    unordered_set<string> known,wanted;
    Scan rows(file,"SELECT board FROM strategy");
    while(rows.next())known.emplace(rows.value(0));
    paths.each([&](const string &,const Position &p){
        auto b=ledger::identity(p);
        if(!known.contains(b) && wanted.insert(b).second)cout<<b;
    });
    cerr<<"ask\t"<<paths.gaps.size()<<'\t'<<paths.ancestors.size()<<'\t'<<wanted.size()<<'\n';
}
void readKeys(bool answers){
    string key(width,0),json;
    while(cin.read(key.data(),width)){
        auto &s=indexByBoard[key];
        if(!answers)continue;
        char kind;
        if(!cin.get(kind) || (kind!='R' && kind!='I') ||
           !getline(cin,json) || cin.eof() || json.empty() || json.size()>maxTree)
            throw runtime_error("bad answer");
        offer(s,kind,json);
    }
    if(!cin.eof() || cin.bad() || cin.gcount())throw runtime_error("truncated data");
}
bool risk(string_view msg){
    return msg.find("repetition")!=msg.npos || msg.find("draw")!=msg.npos ||
           msg.find("too deep")!=msg.npos || msg.find("clock")!=msg.npos;
}
void match(const char *file, const Paths &paths){
    ifstream existing(file);
    if(!existing)throw runtime_error("missing target");
    ledger::Library db(file);
    Store fresh;
    size_t rejected=0,duplicates=0,used=0;
    // Process a fixed cut. All matches are replayed at the receiving
    // history. An unsafe child is unavailable even if its board matches.
    auto publish=[&](const string &key,Proof p,char kind){
        if(used+p.json.size()>maxBytes){++limited;return;}
        used+=p.json.size();
        cerr<<kind<<'\t'<<key<<'\t'<<(p.win?1:-1)<<'\t'<<p.nodes<<'\t'
            <<(paths.roots.contains(key)?"root":paths.gaps.contains(key)?"gap":
               paths.ancestors.contains(key)?"above":"child")<<'\n';
        cout<<key<<'\t'<<p.json<<'\n';
        retain(fresh,key,move(p));
    };
    paths.each([&](const string &k,const Position &p){
        auto it=indexByBoard.find(ledger::identity(p));
        if(it==indexByBoard.end() || !it->second.kind)return;
        try {
            if(db.find(k,p)){++duplicates;return;}
            publish(k,verify(k,it->second.proof),it->second.kind);
        } catch(const runtime_error &e){
            if(!risk(e.what()))throw;
            ++rejected;
        }
    });
    // Only revisit parents of a new certificate. A single losing child is
    // sufficient for a win. A loss needs every legal move, including those
    // missing from the search plan. Existing siblings never count as new.
    for(auto it=paths.ancestors.rbegin();it!=paths.ancestors.rend();++it){
        const auto &k=*it;
        if(fresh.contains(k))continue;
        Replay r{{},{}};
        auto b=follow(k,r).board;
        auto m=legal(b);
        bool touched=false;
        vector<string> missing;
        for(int i=0;i<m.count;++i){
            auto child=k+Replay::uci(m.items[i]);
            if(fresh.contains(child))touched=true;
            else missing.push_back(child);
        }
        if(!touched || db.find(k,b))continue;
        auto proof=compose(k,fresh);
        if(!proof){
            Store support;
            bool complete=true;
            size_t bytes=0;
            for(auto &child:missing){
                try{
                    Replay h{{},{}};
                    auto p=follow(child,h);
                    auto w=db.find(child,p.board);
                    if(w && w->sign>0 && (bytes+=w->json.size())<=maxBytes){
                        retain(support,child,{true,w->nodes,move(w->json)});
                        continue;
                    }
                    if(!w)if(auto term=compose(child,{});term && term->win){
                        retain(support,child,move(*term));continue;
                    }
                }catch(const runtime_error &e){if(!risk(e.what()))throw;}
                complete=false;break;
            }
            if(complete){
                fresh.merge(support);
                proof=compose(k,fresh);
                for(auto &child:missing)fresh.erase(child);
            }
        }
        if(proof)publish(k,move(*proof),'P');
    }
    cerr<<"match\t"<<fresh.size()<<'\t'<<duplicates<<'\t'<<rejected<<'\t'
        <<used<<'\t'<<limited<<'\n';
}
}
int main(int argc,char **argv) try {
    ios::sync_with_stdio(false); cin.tie(nullptr);
    string mode=argc>=2?argv[1]:"";
    if(argc==4 && mode=="ask")request(argv[2],Paths(argv[3]));
    else if(argc==3 && mode=="mine"){readKeys(false);mine(argv[2]);}
    else if(argc==4 && mode=="match"){readKeys(true);match(argv[2],Paths(argv[3]));}
    else throw runtime_error("relay ask DB GAPS | mine DB | match DB GAPS");
    if(!cout.flush() || !cerr.flush()) throw runtime_error("write failed");
} catch(const exception &e){cerr<<e.what()<<'\n';return 1;}
