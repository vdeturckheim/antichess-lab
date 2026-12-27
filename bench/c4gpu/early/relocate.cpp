// Look up a candidate strategy with one piece relocated. Never infer a result
// from similarity: the destination checker must accept the entire JSON tree.
#define main replay_cli
#include "tests/replay.cpp"
#undef main
#include <unordered_map>
#include <cstring>
using namespace std;
namespace {
struct Target {string key,proof; Position p; int clock;};
struct Entry {size_t index; int square;};
unordered_multimap<size_t,Entry> indexByRest;
vector<Target> targets;
size_t attempts=0,accepted=0;
size_t signature(Position p,int sq){
    auto pc=p.squares[sq];
    p.squares[sq]=0;
    size_t h=hash<string_view>{}({reinterpret_cast<const char*>(p.squares),64});
    return h ^ (size_t(pc)<<16) ^ (size_t(p.side)<<8) ^ uint8_t(p.ep);
}
void offer(Position src,string_view proof){
    for(int sq=0;sq<64;++sq){
        if(!src.squares[sq])continue;
        auto [begin,end]=indexByRest.equal_range(signature(src,sq));
        for(;begin!=end;++begin){
            auto [i,to]=begin->second;
            auto& t=targets[i];
            if(!t.proof.empty() || src.squares[to] || src.side!=t.p.side ||
               src.ep!=t.p.ep || t.p.squares[to]!=src.squares[sq])continue;
            auto copy=src;
            swap(copy.squares[to],copy.squares[sq]);
            if(memcmp(t.p.squares,copy.squares,64))continue;
            ++attempts;
            Replay check{proof};
            try{check.check(t.p,t.clock);}
            catch(const runtime_error&){continue;}
            if(!check.json.empty())continue;
            ++accepted;
            t.proof=proof;
        }
    }
}
int clockOf(const string& f){
    istringstream in(f);string x;int c;
    if(!(in>>x>>x>>x>>x>>c)||c<0)throw runtime_error("bad clock");
    return c;
}
}
int main(int argc,char** argv)try{
    if(argc!=4)throw runtime_error("relocate all.tsv targets.tsv certificates.tsv");
    ifstream all(argv[1]),todo(argv[2]),journal(argv[3]);
    if(!all||!todo||!journal)throw runtime_error("open failed");
    unordered_map<string,string> registered;
    string key,f;
    while(getline(all,key,'\t')&&getline(all,f)){
        auto [it,added]=registered.emplace(key,f);
        if(!added&&it->second!=f)throw runtime_error("ambiguous key");
    }
    while(getline(todo,key,'\t')&&getline(todo,f)){
        if(registered.at(key)!=f)throw runtime_error("unregistered target");
        targets.push_back({key,{},parse(f),clockOf(f)});
    }
    indexByRest.reserve(targets.size()*15);
    for(size_t i=0;i<targets.size();++i){
        auto& p=targets[i].p;
        for(int sq=0;sq<64;++sq)if(p.squares[sq])
            indexByRest.emplace(signature(p,sq),Entry{i,sq});
    }
    size_t sources=0;
    while(getline(journal,key,'\t')&&getline(journal,f)){
        const auto& fen=registered.at(key);
        auto p=parse(fen);
        Replay source{f};
        source.check(p,clockOf(fen));
        if(!source.json.empty())throw runtime_error("bad source");
        offer(p,f);
        ++sources;
    }
    if(!all.eof()||!todo.eof()||!journal.eof())throw runtime_error("read failed");
    for(auto& t:targets)if(!t.proof.empty())cout<<t.key<<'\t'<<t.proof<<'\n';
    cerr<<"sources "<<sources<<" targets "<<targets.size()<<" attempts "<<attempts<<" accepted "<<accepted<<'\n';
    return cout.flush()?0:2;
}catch(const exception& e){cerr<<e.what()<<'\n';return 2;}
