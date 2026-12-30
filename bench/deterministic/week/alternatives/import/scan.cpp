// Screen by geometry only. No candidate is retained until proof replay has
// succeeded in the exact destination history. The shell then rechecks both
// histories with two separately built rule engines.
#define ANTICHESS_CHECK_LIBRARY
#define REPLAY_SUBTREE
#define OVERLAP_HISTORY
#include "bench/deterministic/check.cpp"
#include <map>
#include <fstream>
#include <unordered_map>
using namespace std;
namespace {
struct Hit {string donor,key,proof;int clock,srcClock;};
unordered_map<string,vector<string>> goals;
map<string,Hit> outcomes;
string source;
string shape(const Position& p) {
    return string(reinterpret_cast<const char*>(p.squares),64)+char(p.side);
}
void add(string key,Position p,int left) {
    if(key.starts_with("xc2c4b7b5")||key.starts_with("xc2c4b8c6b2b4"))return;
    if(key.size()>=9)goals[shape(p)].push_back(key);
    if(!left)return;
    const auto moves=legal(p);
    for(int i=0;i<moves.count;i++){
        auto m=moves.items[i];
        add(key+Replay::uci(m),play(p,m),left-1);
    }
}
string reconstruct(const vector<Position>& path,const Position& p){
    string key="x";
    for(size_t i=0;i<path.size();i++){
        const auto& a=path[i]; const auto& b=i+1==path.size()?p:path[i+1];
        auto moves=legal(a);
        string step;
        for(int j=0;j<moves.count;j++){
            auto m=moves.items[j];
            auto t=play(a,m);
            if(t.side==b.side&&t.ep==b.ep&&equal(t.squares,t.squares+64,b.squares)){
                if(!step.empty())throw runtime_error("ambiguous donor move");
                step=Replay::uci(m);
            }
        }
        if(step.empty())throw runtime_error("donor history missing");
        key+=step;
    }
    return key;
}
void inspect(const Position& p,string_view candidate,int clock,const vector<Position>& path,bool win){
    if(path.size()>11)return;
    auto it=goals.find(shape(p)); if(it==goals.end())return;
    for(auto& k:it->second){
        auto prev=outcomes.find(k);
        if(prev!=outcomes.end()&&prev->second.proof.size()<=candidate.size())continue;
        Replay r{candidate,{}};
        int dst;
        try {
            auto q=follow(k,r);dst=q.clock;
            if(!equal(q.board.squares,q.board.squares+64,p.squares)||q.board.side!=p.side)continue;
            if(win!=r.check(q.board,q.clock)||!r.json.empty())continue;
        }catch(const exception&){continue;}
        outcomes[k]={source,reconstruct(path,p),string(candidate),dst,clock};
    }
}
}
int main(int argc,char** argv)try{
    Replay starts{{},{}};
    if(argc==1) add("xc2c4",follow("xc2c4",starts).board,4);
    else if(argc==3){
        // For a focused cut give explicit histories and a depth beyond them.
        ifstream cut(argv[1]);
        int depth=stoi(argv[2]);
        if(depth<0||depth>4)throw runtime_error("depth must be in 0..4");
        string prefix;
        while(getline(cut,prefix)){
            if(!prefix.starts_with("xc2c4"))throw runtime_error("expected c4 history");
            Replay r{{},{}};
            add(prefix,follow(prefix,r).board,depth);
        }
        if(!cut.eof()||cut.bad()||goals.empty())throw runtime_error("invalid or empty cut");
    }else throw runtime_error("usage: scan [histories depth]");
    string row;
    size_t count=0,n=0;
    while(getline(cin,row)){
        auto tab=row.find('\t');
        if(tab==string::npos)throw runtime_error("malformed donor");
        source=row.substr(0,tab);
        if(source.starts_with("xc2c4"))continue;
        Replay r{string_view(row).substr(tab+1),{}};
        auto start=follow(source,r);
        r.inspect=inspect;
        r.check(start.board,start.clock);
        if(!r.json.empty())throw runtime_error("trailing bytes");
        count++;n+=r.nodes;
    }
    if(!cin.eof()||cin.bad()||!count)throw runtime_error("invalid input");
    for(auto& [k,h]:outcomes)cout<<k<<'\t'<<h.donor<<'\t'<<h.key<<'\t'<<h.clock<<'\t'<<h.srcClock<<'\t'<<h.proof<<'\n';
    cerr<<count<<" donors, "<<n<<" nodes, "<<goals.size()<<" indexed shapes, "<<outcomes.size()<<" hits\n";
    return !cout.flush();
}catch(const exception& e){cerr<<source<<" "<<e.what()<<'\n';return 1;}
