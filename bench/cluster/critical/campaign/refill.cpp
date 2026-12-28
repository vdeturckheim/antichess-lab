// Filter a ranked deep batch. Assumes a fixed four-wave mode/budget cycle.
// This is scheduling only. A deferred position stays in the open graph.
#include <algorithm>
#include <fstream>
#include <iostream>
#include <string>
#include <unordered_set>
#include <unordered_map>
#include <vector>
using namespace std;
string fen(const string& row) {
    auto t=row.find('\t');
    if(t==string::npos || t+1==row.size())throw runtime_error("invalid task");
    return row.substr(t+1);
}
int main(int argc,char**argv) try {
    if(argc!=4)return 2;
    int width=stoi(argv[1]),wave=stoi(argv[2]);
    if(width<1||wave<1)return 2;
    unordered_set<string> recent,chosen;
    string row;
    for(int i=wave-4;i>0 && wave-i<=64;i-=4){
        string dir="waves/"+to_string(i);
        if(!ifstream(dir+"/complete"))continue;
        ifstream in(dir+"/deep");
        while(getline(in,row))recent.insert(fen(row));
    }
    vector<string> picks,held;
    while(getline(cin,row)){
        string f=fen(row);
        if(!chosen.insert(f).second)continue;
        (recent.contains(f)?held:picks).push_back(row);
    }
    if(picks.empty()&&held.empty())return 3;
    size_t need=held.size();
    if(need){
        ifstream open(argv[3]);
        if(!open)return 4;
        // Prefer a different third-move pair per replacement, then fill
        // further slots from those branches. Rotate ties on each wave.
        // Optional local archive of scored moves. Only order legal open
        // rows already present in the live graph, even when scores age.
        unordered_map<string,double> score,best;
        ifstream ranks("motifs.tsv");
        string parent,child;
        double value;
        int replies;
        while(ranks>>parent>>child>>value>>replies){
            if(!best.contains(parent)||best[parent]<value)best[parent]=value;
            score[child]=value;
        }
        vector<pair<size_t,string>> candidates;
        while(getline(open,row)){
            auto len=row.find('\t');
            if(len>size_t(width+20))continue;
            auto f=fen(row);
            if(chosen.contains(f)||recent.contains(f))continue;
            auto jitter=hash<string>{}(row+to_string(wave))%4096;
            size_t priority=len*1024+jitter;
            string key=row.substr(0,len);
            if(score.contains(key) && len>=4){
                // For these opening paths there are no promotions.
                auto p=key.substr(0,len-4);
                if(best.contains(p) && score[key]>=best[p]-0.5)
                    priority-=min(priority,size_t(8192));
            }
            candidates.emplace_back(priority,row);
        }
        sort(candidates.begin(),candidates.end());
        unordered_set<string> branches;
        for(int pass=0;pass<2 && need;pass++){
            for(auto& [_,r]:candidates){
                if(!pass&&!branches.insert(r.substr(0,min(r.find('\t'),size_t(width+4)))).second)continue;
                if(!chosen.insert(fen(r)).second)continue;
                picks.push_back(r);
                if(!--need)break;
            }
        }
    }
    for(auto& p:picks)cout<<p<<'\n';
    for(size_t i=0;i<need;++i)cout<<held[i]<<'\n';
    cerr<<wave<<" "<<held.size()<<" "<<held.size()-need<<"\n";
    return cout?0:5;
} catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
