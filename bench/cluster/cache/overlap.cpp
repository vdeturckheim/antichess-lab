// Profile verified trees. Board overlap is only a candidate for replay.
#define OVERLAP_HISTORY
#include "index.hpp"
struct Key {
    array<uint8_t,64> squares;
    int side,ep;
    bool operator==(const Key&)const=default;
};
struct Hash{
    size_t operator()(const Key& k)const{
        return hash<string_view>{}({(const char*)k.squares.data(),64});
    }
};
unordered_map<Key,string_view,Hash> earlier;
size_t validTrees=0;
bool valid=false;
bool loading=true,small=false,matched=false;
struct Row{size_t nodes,internal,overlap,passed;};
Row rows[33]{};
void visit(const Position& p,string_view json,int clock,const vector<Position>& path,bool expected){
    int pieces=count_if(p.squares,p.squares+64,[](auto c){return c!=0;});
    auto& r=rows[pieces];
    ++r.nodes;
    if(json.ends_with("[]}"))return;
    ++r.internal;
    Key k{{},p.side,p.ep};
    copy_n(p.squares,64,k.squares.begin());
    if(pieces<=6)small=true;
    if(loading){
        auto [it,fresh]=earlier.emplace(k,json);
        if(!fresh&&it->second.size()>json.size())it->second=json;
    }else if(auto it=earlier.find(k);it!=earlier.end()){
        ++r.overlap;matched=true;
        Replay candidate{it->second};
        candidate.path=path;
        bool result;
        try{result=candidate.check(p,clock);}catch(const runtime_error&){return;}
        if(!candidate.json.empty()||result!=expected)throw runtime_error("inconsistent result");
        ++r.passed;valid=true;
    }
}
void scan(string positions,string journal,int limit){
    ifstream input(positions),trees(journal);
    unordered_map<string,string> fen;
    string k,f;
    while(getline(input,k,'\t')&&getline(input,f))fen.emplace(k,f);
    int n=0,s=0,m=0;
    static deque<string> keep;
    while(n<limit&&getline(trees,k,'\t')&&getline(trees,f)){
        small=matched=valid=false;
        if(loading)keep.emplace_back(move(f));
        Replay test{loading?keep.back():f};
        test.inspect=visit;
        test.check(parse(fen.at(k)),halfmove(fen.at(k)));
        if(!test.json.empty())throw runtime_error("trailing data");
        ++n;s+=small;m+=matched;validTrees+=valid;
    }
    if(n!=limit)throw runtime_error("short input");
    cerr<<n<<','<<s<<','<<m<<','<<validTrees<<'\n';
    for(int i=1;i<=32;i++){
        auto& r=rows[i];
        if(r.nodes)cout<<(loading?"e3":"c4")<<','<<i<<','<<r.nodes<<','<<r.internal<<','<<r.overlap<<','<<r.passed<<'\n';
        r={};
    }
}
int main(){
    scan("e3/roots","e3/journal",1961);
    loading=false;
    scan("all.tsv","private/certificates.tsv",100000);
}
