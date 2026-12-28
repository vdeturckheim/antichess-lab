// Ranking only. The verifier remains the sole source of solved signs.
#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <fstream>
#include <iostream>
#include <queue>
#include <string>
#include <unordered_map>
#include <unordered_set>
using namespace std;

struct Stats {
    double balance = 0, effort = 0, path = 0;
    int visits = 0, open = 24;
    bool attacker = false, active = false;
    int win = 0, loss = 0;
    double needWin = 0, needLoss = 0;
    void inherit(const Stats& parent) {
        // A child loss wins its parent. A child win only loses its parent
        // when all the other replies have already been proved winning.
        loss = 1 + parent.win;
        win = parent.open == 1 ? 1 + parent.loss : 0;
        needLoss = parent.needWin;
        needWin = parent.needLoss + log(double(max(1,parent.open)));
    }
};
using Pick = pair<double,string>;
int main(int argc, char** argv) try {
    if(argc != 7) return 2;
    const size_t width=stoul(argv[1]);
    if(width<1 || width>216)return 2;
    bool closure=getenv("CLOSURE")!=nullptr;
    bool white=getenv("TARGET_WHITE")!=nullptr;
    bool pressure=getenv("PRESSURE")!=nullptr;
    int wave = stoi(argv[2]), limit = stoi(argv[3]);
    if(limit < 1) return 2;
    ifstream estimates(argv[4]), source(argv[5]), status("latest.tsv");
    if(!source || !status || !estimates) return 2;
    unordered_map<string,Stats> stats;
    string key, line;
    unsigned p,d,expanded;
    int sign;
    while(estimates >> key >> p >> d >> expanded >> sign){
        if(sign || !p || !d || max(p,d)>=1000000000) continue;
        auto& t=stats[key];
        t.balance+=clamp(log(double(p)/d),-6.,6.);
        t.effort+=log1p(min(p,d));
        ++t.visits;
    }
    if(!estimates.eof()) return 3;
    // status is lexicographic, so ordinary ancestors precede descendants.
    // Only the side seeking a forced win gets to choose its own moves.
    while(getline(status,line)){
        auto pos=line.find('\t');
        key=line.substr(0,pos);
        if(line.compare(pos,3,"\t0\t")) continue;
        auto& t=stats[key];
        t.active=true;
        t.attacker=line.find(white?" w ":" b ",pos)!=string::npos;
        t.open=stoi(line.substr(pos+3));
        if(key.size()<=width) continue;
        auto it=stats.find(key.substr(0,key.size()-4));
        if(it==stats.end() && key.size()>width+4)
            it=stats.find(key.substr(0,key.size()-5));
        if(it==stats.end()) continue;
        auto& parent=it->second;
        if(closure && parent.active)t.inherit(parent);
        t.path=parent.path;
        if(parent.attacker && parent.open>1 && t.visits)
            t.path+=clamp(2.-t.balance/t.visits,0.,5.)*0.8;
        if(!parent.attacker && parent.open<=3) t.path-=0.55;
    }
    bool deep=string(argv[5]).ends_with("todo.tsv");
    unordered_map<string,priority_queue<Pick>> groups;
    while(getline(source,line)){
        auto pos=line.find('\t');
        if(pos==string::npos || pos>216 || pos<width) continue;
        key=line.substr(0,pos);
        auto it=stats.find(key);
        if(it==stats.end() && pos>=width+4) it=stats.find(key.substr(0,pos-4));
        if(it==stats.end() && pos>=width+5) it=stats.find(key.substr(0,pos-5));
        Stats t=it==stats.end()?Stats{}:it->second;
        double score=(pos-width)*(pressure?0.025:0.055)+t.path*(pressure?1.8:1.);
        if(t.open==1)score-=pressure?3.:1.5;
        if(deep && t.visits){
            double target=(t.attacker?1:-1)*t.balance/t.visits;
            score+=0.60*t.effort/t.visits+1.45*t.visits;
            score+=wave%5==0 ? -abs(target) : 0.55*target;
        }
        if(closure){
            if(it!=stats.end() && it->first!=key){
                Stats child;
                if(it->second.active)child.inherit(it->second);
                t=child;
            }
            // Compare both possible outcomes. Reduce the effective depth
            // by the number of ancestors each outcome immediately settles.
            double b=t.visits?t.balance/t.visits:0;
            double cost=t.visits?0.35*t.effort/t.visits+1.6*t.visits:0;
            double win=0.85*t.needWin-1.8*t.win+0.45*b;
            double loss=0.85*t.needLoss-1.8*t.loss-0.45*b;
            score=cost+0.35*(pos-width)+min(win,loss);
        }
        score+=double(hash<string>{}(key+to_string(wave))%10000)/5000;
        auto& q=groups[key.substr(0,width)];
        if(int(q.size())<limit || score<=q.top().first){
            q.emplace(score,line);
            if(int(q.size())>limit)q.pop();
        }
    }
    vector<pair<int,Pick>> picks;
    for(auto& [_,q]:groups)while(!q.empty()){
        picks.emplace_back(int(q.size()),q.top());q.pop();
    }
    sort(picks.begin(),picks.end());
    unordered_set<string> seen;
    for(auto& [_,item]:picks){
        auto& row=item.second;
        if(!seen.emplace(row.substr(row.find('\t')+1)).second)continue;
        cout<<row<<'\n';
        if(!--limit)break;
    }
    return seen.empty()?4:0;
} catch(const exception& e){cerr<<e.what()<<'\n';return 2;}
