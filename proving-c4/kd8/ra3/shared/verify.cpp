#include "../../candidates/prefix.hpp"

Prefix walk(Prefix p,string path){
    istringstream words(path);
    for(string m;words>>m;)p=p.next(m);
    return p;
}
string stateKey(const Prefix &p){
    return string((const char*)p.board.squares,64)+char(p.board.side)+
           char(p.board.ep)+char(p.clock);
}
map<string,Prefix> children(const Prefix &p){
    map<string,Prefix> result;
    auto moves=legal(p.board);
    for(int i=0;i<moves.count;i++){
        string m=Replay::uci(moves.items[i]);
        result.emplace(m,p.next(m));
    }
    return result;
}
int main() try {
    auto base=afterKd8().next("d2d1");
    map<string,vector<Prefix>> routes;
    for(auto approach:{"d7c5 b4c5 g7g5 c1g5","g7g5 c1g5 d7c5 b4c5"}){
        auto ra3=walk(walk(base,approach),"f8g7 g5e7 d8e7 a2a3");
        auto a=walk(ra3,"g7a1 a3a1"),c=walk(ra3,"g7c3 a3c3");
        for(auto &[black,p]:children(a)){
            for(auto &[move,q]:children(p)){
                if(!move.starts_with("a1"))continue;
                auto dest=move.substr(2);
                auto other=children(c.next(black));
                auto it=other.find("c3"+dest);
                if(it==other.end()||stateKey(q)!=stateKey(it->second))continue;
                auto &group=routes[black+dest];
                group.push_back(q);
                group.push_back(it->second);
            }
        }
    }
    if(routes.size()!=34)return 1;
    string key,json;
    map<string,map<string,bool>> result;
    size_t nodes=0;
    set<string> seen;
    while(getline(cin,key,'\t')){
        if(!getline(cin,json)||key.size()!=10||!seen.insert(key).second)return 2;
        auto name=key.substr(0,6),reply=key.substr(6);
        for(auto &route:routes.at(name)){
            auto root=route.next(reply);
            Replay r{json};
            r.path=root.path;
            bool win=r.check(root.board,root.clock);
            if(!r.json.empty())return 3;
            auto [it,added]=result[name].emplace(reply,win);
            if(!added&&it->second!=win)return 4;
            nodes+=r.nodes;
        }
    }
    cout<<"black17,rook18,white_wins,white_losses,open\n";
    for(auto &[name,group]:routes){
        if(group.size()!=4)return 5;
        int count=children(group.front()).size(),wins=0;
        for(auto &[reply,win]:result[name])wins+=win;
        cout<<name.substr(0,4)<<','<<name.substr(4)<<','<<wins<<','
            <<result[name].size()-wins<<','<<count-result[name].size()<<'\n';
    }
    cerr<<nodes<<" nodes including all four approaches\n";
} catch(const exception &e){
    cerr<<e.what()<<'\n';
    return 6;
}
