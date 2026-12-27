// Recover complete strategies from a frozen, path-keyed proof journal.
#define REPLAY_SUBTREE
#define main replay_cli
#include "tests/replay.cpp"
#undef main
#include <unordered_map>
#include <cstring>
using namespace std;
namespace {
struct State {
    Position p;
    int clock;
};
State decode(const string& fen) {
    istringstream in(fen);
    string x;
    int clock;
    if(!(in>>x>>x>>x>>x>>clock)||clock<0) throw runtime_error("bad clock");
    return {parse(fen),clock};
}
struct Hash {
    size_t operator()(const Position& p) const {
        return hash<string_view>{}(string_view(reinterpret_cast<const char*>(p.squares),64));
    }
};
struct Same {
    bool operator()(const Position& a,const Position& b) const {
        return a.side==b.side && a.ep==b.ep && !memcmp(a.squares,b.squares,64);
    }
};
struct Target {string key,proof;int clock;bool root=false;};
unordered_map<Position,vector<Target>,Hash,Same> wanted;
size_t rejected=0;
void collect(const Position& p,string_view json,bool root) {
    auto it=wanted.find(p);
    if(it==wanted.end())return;
    for(auto& t:it->second){
        if(!t.proof.empty() && t.proof.size()<=json.size() && (!root || t.root))continue;
        Replay candidate{json};
        try{
            candidate.check(it->first,t.clock);
            if(!candidate.json.empty())throw runtime_error("trailing data");
        } catch(const runtime_error&){++rejected;continue;}
        if(t.proof.empty() || json.size()<t.proof.size())t.proof=json;
        t.root|=root;
    }
}
}
int main(int argc,char**argv)try {
    if(argc!=4)throw runtime_error("harvest all.tsv todo.tsv certificates.tsv >recovered.tsv");
    ifstream all(argv[1]),todo(argv[2]),journal(argv[3]);
    if(!all||!todo||!journal)throw runtime_error("input");
    unordered_map<string,string> registered;
    string key,fen;
    while(getline(all,key,'\t')&&getline(all,fen)){
        auto [it,added]=registered.emplace(key,fen);
        if(!added && it->second!=fen)throw runtime_error("ambiguous path");
    }
    size_t targets=0,skipped=0;
    while(getline(todo,key,'\t')&&getline(todo,fen)){
        auto it=registered.find(key);
        if(it==registered.end()||it->second!=fen){++skipped;continue;}
        auto s=decode(fen);
        wanted[s.p].push_back({key,{},s.clock});
        ++targets;
    }
    string row;
    size_t sources=0,nodes=0;
    while(getline(journal,row)){
        auto tab=row.find('\t');
        if(tab==string::npos) throw runtime_error("bad journal");
        auto s=decode(registered.at(row.substr(0,tab)));
        Replay source{string_view(row).substr(tab+1)};
        source.visitSubtree=collect;
        source.check(s.p,s.clock);
        if(!source.json.empty())throw runtime_error("trailing source data");
        ++sources;nodes+=source.nodes;
    }
    if(!all.eof()||!todo.eof()||!journal.eof())throw runtime_error("read error");
    // Nothing leaves the process until every source has passed replay.
    size_t roots=0,inside=0;
    for(auto& [_,list]:wanted)for(auto& t:list)if(!t.proof.empty()){
        cout<<t.key<<'\t'<<t.proof<<'\n';
        if(t.root)++roots;else ++inside;
    }
    cerr<<"sources "<<sources<<" nodes "<<nodes<<" targets "<<targets<<" skipped "<<skipped
        <<" root "<<roots<<" nested-only "<<inside<<" rejected "<<rejected<<'\n';
    return cout.flush()?0:2;
}catch(const exception& e){cerr<<e.what()<<'\n';return 2;}
