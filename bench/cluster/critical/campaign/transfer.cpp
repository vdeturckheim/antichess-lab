// Can an entire White strategy transfer verbatim to another third-move pair?
#include "proving-c4/kd8/candidates/prefix.hpp"
int main() try {
    map<string,string> book;
    string key,json;
    while(getline(cin,key,'\t')){
        if(!getline(cin,json)||key.size()!=25||!key.starts_with("xc2c4b7b5c4b5d7d6")||
           !book.emplace(key,json).second)return 2;
    }
    if(book.empty())return 3;
    Prefix d{parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1")};
    for(auto m:{"c2c4","b7b5","c4b5","d7d6"})d=d.next(m);
    map<string,int> errors;
    set<string> stems;
    for(auto& [k,_]:book)stems.insert(k.substr(17,4));
    for(auto m:{"g2g4","b5b6"})stems.insert(m);
    int total=0,tries=0,won=0;
    for(const auto& a:stems){
        auto p=d.next(a);auto moves=legal(p.board);
        for(int i=0;i<moves.count;i++){
            auto b=Replay::uci(moves.items[i]);
            auto q=p.next(b);
            string id="xc2c4b7b5c4b5d7d6"+a+b;
            if(book.contains(id))continue;
            ++total;
            for(auto& [source,s]:book){
                ++tries;
                Replay r{s};r.path=q.path;
                try {
                    if(!r.check(q.board,q.clock)||!r.json.empty())return 4;
                    cout<<id<<'\t'<<s<<'\n';
                    ++won;
                    break;
                } catch(const runtime_error& e){++errors[e.what()];}
            }
        }
    }
    cerr<<total<<" targets, "<<tries<<" attempts, "<<won<<" wins\n";
    for(auto [reason,count]:errors)cerr<<reason<<": "<<count<<'\n';
} catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
