// Rank unregistered edges by the cascading value of either certified sign.
// A loss for the mover is sufficient. A win requires all sibling wins.
#define main rank_reference
#include "bench/c4gpu/early/rank.cpp"
#undef main
#include "bench/c4gpu/early/perflab/cascade.hpp"
#include "src/fen.hpp"
#include <map>
#include <set>
int main(int argc,char**argv){
    if(argc!=4)return 2;
    Cascade c;
    c.load(argv[1]);
    const int limit=stoi(argv[3]);
    if(limit<=0)return 2;
    bool tactical=getenv("TACTICAL");
    map<View,unsigned> degree;
    if(tactical){
        View entries=c.storage;
        while(!entries.empty()){
            auto entry=field(entries,'\n');
            auto key=field(entry,'\t');
            if(field(entry,'\t')!="0")continue;
            field(entry,'\t');
            degree.emplace(key,num(field(entry,'\t')));
        }
    }
    string text=readAll(argv[2]);
    View rows=text;
    struct Group{
        double value=0;
        vector<View> lines;
    };
    map<View,Group> pool;
    while(!rows.empty()){
        auto line=field(rows,'\n'),fen=line;
        auto key=field(fen,'\t');
        if(key.empty()||fen.empty())return 3;
        auto parent=Cascade::parent(key);
        auto it=c.open.find(parent);
        if(it==c.open.end()||!it->second||(!tactical&&it->second>4)||(tactical&&degree.at(parent)<2))continue;
        auto &g=pool[parent];
        g.lines.push_back(line);
        if(g.lines.size()==1){
            bool black=fen.find(" b ")!=View::npos;
            unsigned a=c.depth(key,!black),b=c.depth(key,black);
            // Extra weight for White wins and for closing an entire group.
            g.value=(1+2*a+b+2./it->second)/(1+0.018*key.size());
        }
    }
    vector<pair<double,View>> order;
    for(auto &[parent,g]:pool)
        if(g.lines.size()==c.open.at(parent)){
            if(!tactical){order.emplace_back(-g.value,parent);continue;}
            // Seek refutations of untried moves that enter a forcing capture run.
            for(auto line:g.lines){
                auto fen=line;
                auto key=field(fen,'\t');
                auto p=anti::parse(string(fen));
                int drops=0;
                for(int i=0;i<10;i++){
                    auto moves=anti::legal(p);
                    if(moves.count!=1)break;
                    auto m=moves.items[0];
                    drops+=p.squares[m.to]!=0;
                    p=anti::play(p,m);
                }
                if(!drops&&g.lines.size()>3)continue;
                int men=count_if(p.squares,p.squares+64,[](auto pc){return pc!=0;});
                auto score=g.value+2*drops-0.65*men-0.06*key.size();
                order.emplace_back(-score,line);
            }
        }
    sort(order.begin(),order.end());
    set<View> seen;
    map<View,int> count;
    int n=0;
    if(tactical){
        for(auto [score,line]:order){
            auto fen=line;
            auto key=field(fen,'\t');
            if(!seen.insert(fen).second)continue;
            cout<<line<<'\n';
            if(++n==limit)return 0;
        }
        return 4;
    }
    for(int quota:{8,32,limit}){
        for(auto [priority,parent]:order){
            auto &g=pool.at(parent);
            auto stem=parent.substr(0,min<size_t>(parent.size(),57));
            if(count[stem]>=quota||n+int(g.lines.size())>limit)continue;
            for(auto line:g.lines){
                auto fen=line.substr(line.find('\t')+1);
                if(!seen.insert(fen).second)continue;
                cout<<line<<'\n';
                ++count[stem];
                if(++n==limit)return 0;
            }
        }
    }
    return 4;
}
