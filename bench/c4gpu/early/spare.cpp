// Rank an immutable copy of the last active frontier for an extra GPU batch.
// Input paths are only scheduling hints. Require the exact path AND FEN
// that the main loop registered, since transpositions can change the path.
#include <algorithm>
#include <cmath>
#include <fstream>
#include <iostream>
#include <string>
#include <unordered_map>
#include <vector>
using namespace std;
struct Task {
    string fen;
    double score=1e12;
    bool skip=false;
};
int main(int argc,char** argv) {
    if(argc!=5 && argc!=6) return 2;
    unsigned limit=64;
    if(argc==6){
        char extra;
        if(sscanf(argv[5],"%u%c",&limit,&extra)!=1 || limit<1 || limit>256) return 2;
    }
    ifstream todo(argv[1]), status(argv[2]), estimates(argv[3]), tried(argv[4]);
    if(!todo || !status || !estimates || !tried) return 2;
    unordered_map<string,Task> tasks;
    tasks.reserve(400000);
    string k,f,line;
    while(getline(todo,k,'\t') && getline(todo,f)) tasks.emplace(k,Task{f});
    while(getline(tried,k)) if(auto it=tasks.find(k);it!=tasks.end()) it->second.skip=true;
    while(getline(estimates,k,' ') && getline(estimates,line)){
        auto it=tasks.find(k);
        if(it==tasks.end() || it->second.skip) continue;
        unsigned pn,dn,expanded;
        int outcome;
        if(sscanf(line.c_str(),"%u %u %u %d",&pn,&dn,&expanded,&outcome)!=4) return 2;
        if(outcome || !pn || !dn || expanded>180000) {it->second.skip=true;continue;}
        auto& t=it->second;
        bool white=t.fen.find(" w ")!=string::npos;
        // Prefer short outstanding obligations, including cheap refutations.
        t.score=log1p(min(pn,dn)) + 0.025*k.size() + ((pn<dn)==white ? 0 : 0.45);
    }
    vector<pair<double,string>> ranked;
    while(getline(status,k,'\t') && getline(status,line)){
        auto it=tasks.find(k);
        if(it==tasks.end() || it->second.skip || it->second.score>1e10) continue;
        int sign,open,degree;
        if(sscanf(line.c_str(),"%d %d %d",&sign,&open,&degree)!=3) return 2;
        auto& t=it->second;
        if(sign || open<=0 || k.size()>216 || line.substr(line.rfind('\t')+1)!=t.fen) continue;
        ranked.emplace_back(t.score+0.35*log1p(open),k);
    }
    if(!status.eof() || !estimates.eof() || !tried.eof() || !todo.eof()) return 2;
    auto n=min<size_t>(ranked.size(),limit);
    partial_sort(ranked.begin(),ranked.begin()+n,ranked.end());
    for(size_t i=0;i<n;++i){
        auto& k=ranked[i].second;
        cout<<k<<'\t'<<tasks.at(k).fen<<'\n';
    }
}
