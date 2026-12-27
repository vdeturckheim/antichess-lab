// Sample parents with unchosen moves, before the endgame lookup.
#define OVERLAP_HISTORY
#include "../cache/index.hpp"
#define main expand_cli
#include "bench/frontier/expand.cpp"
#undef main
unordered_set<string> candidates;
void visit(const Position &p,string_view json,int clock,const vector<Position>&,bool win){
    if(!win||json.ends_with("[]}"))return;
    int n=count_if(p.squares,p.squares+64,[](auto pc){return pc!=0;});
    if(n<4||n>7)return;
    auto moves=legal(p);
    if(moves.count<2)return;
    auto start=json.find("\"move\":\"");
    if(start==json.npos)throw runtime_error("missing move");
    for(int i=0;i<moves.count;i++){
        auto m=moves.items[i];
        if(json.substr(start+8).starts_with(Replay::uci(m)))continue;
        auto q=play(p,m);
        int men=count_if(q.squares,q.squares+64,[](auto pc){return pc!=0;});
        if(men<4||men>6||!legal(q).count)continue;

        candidates.insert(fen(p,clock,1)); break;
    }
}
int main(){
    ifstream all("all.tsv"),trees("private/certificates.tsv");
    unordered_map<string,string> registered;
    string k,f;
    while(getline(all,k,'\t')&&getline(all,f))registered.emplace(k,f);
    for(int n=0;n<100000 && candidates.size()<512;n++){
        if(!getline(trees,k,'\t')||!getline(trees,f))throw runtime_error("short journal");
        Replay replay{f};
        replay.inspect=visit;
        auto &root=registered.at(k);
        replay.check(parse(root),halfmove(root));
        if(!replay.json.empty())throw runtime_error("trailing data");
    }
    for(auto& s:set<string>(candidates.begin(),candidates.end()))cout<<s<<'\n';
}
