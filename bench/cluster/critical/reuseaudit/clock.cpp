// Replay only the journal roots containing a successful lookup.
// A source offset is meaningful only for the original append-only journal.
#define OVERLAP_HISTORY
#include "bench/cluster/cache/index.hpp"
struct Count {int same=0,higher=0,lower=0;};
unordered_map<uint64_t,vector<pair<int,int>>> queries;
Count counts[4];
const char* start;
static void visit(const Position&,string_view json,int source,const vector<Position>&,bool){
    auto it=queries.find(json.data()-start);
    if(it==queries.end())return;
    for(auto [destination,mode]:it->second){
        if(destination==source)counts[mode].same++;
        else if(destination>source)counts[mode].higher++;
        else counts[mode].lower++;
    }
    queries.erase(it);
}
int main(int argc,char** argv){
    if(argc!=3)throw runtime_error("clock certificates.tsv all.tsv <offsets");
    Mapping data(argv[1]);
    start=data.data;
    string_view all(start,data.n);
    map<string,vector<string_view>> roots;
    set<size_t> seen;
    uint64_t offset;
    int clock,mode;
    while(cin>>offset>>clock>>mode){
        if(offset>=data.n||mode<0||mode>=4)throw runtime_error("bad offset");
        queries[offset].emplace_back(clock,mode);
        size_t first=all.rfind('\n',offset)+1;
        if(!seen.insert(first).second)continue;
        size_t tab=all.find('\t',first),end=all.find('\n',first);
        if(tab>=end||end==all.npos)throw runtime_error("bad journal");
        roots[string(all.substr(first,tab-first))].push_back(all.substr(tab+1,end-tab-1));
    }
    string key,fen;
    ifstream positions(argv[2]);
    while(!roots.empty() && getline(positions,key,'\t') && getline(positions,fen)){
        auto it=roots.find(key);
        if(it==roots.end())continue;
        for(auto json:it->second){
            Replay r{json};
            r.inspect=visit;
            r.check(parse(fen),halfmove(fen));
            if(!r.json.empty())throw runtime_error("bad replay");
        }
        roots.erase(it);
    }
    if(!queries.empty()||!roots.empty()||!cin.eof())throw runtime_error("unmatched subtree");
    for(int m=0;m<4;m++)
        cout<<m<<','<<counts[m].same<<','<<counts[m].higher<<','<<counts[m].lower<<'\n';
}
