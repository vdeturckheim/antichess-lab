// Check the history from the standard starting position in both rule
// implementations and match every required and unresolved child by key.
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#define ANTICHESS_BITS_LIBRARY
#include "bench/deterministic/week/shortcut/bits.cpp"
#include <iostream>
#include <set>
using namespace std;
using MoveKeys = set<string>;
MoveKeys replies(const string& key,bool black) {
    Replay h{{},{}};
    auto a=follow(key,h);
    Audit audit{};
    auto b=audit.start(key);
    audit.push(b);
    require(a.board.side==black && b.board.turn==black && b.quiet==a.clock);
    require(b.board.side[0] && b.board.side[1]);
    auto list=legal(a.board);
    MoveKeys mail,bit;
    for(int i=0;i<list.count;i++) mail.insert(Replay::uci(list.items[i]));
    for(auto m:b.moves()) bit.insert(uci(m));
    require(mail==bit && !mail.empty());
    return mail;
}
void partition(const string& pos,int count,const MoveKeys& open,const string& tag,
               const MoveKeys& dag={}) {
    auto all=replies(pos,false);
    require(int(all.size())==count);
    for(auto& move:open) {
        require(all.erase(move)==1);
        cout<<tag<<"_gap\t"<<pos+move<<'\n';
    }
    for(auto& move:dag) {
        require(all.erase(move)==1);
        cout<<tag<<"_dag\t"<<pos+move<<'\n';
    }
    for(auto& move:all)cout<<tag<<"_tree\t"<<pos+move<<'\n';
}
int main() try {
    string base;
    require(bool(getline(cin,base)) && cin.peek()==EOF);
    require(base.size()==129 && base.starts_with("xc2c4b7b5c4b5d7d6b5b6a7b6d1c2") &&
            base.ends_with("h1a1d6d5"));
    const string top=base+"d2c2c6a7";
    require(replies(top+"c2b3",true)==MoveKeys{"a4b3"});
    partition(top+"c2b3a4b3",25,
      {"a1a2","a1b1","a1e1","a1f1","a1h1","a3b5","e2f1","f2f3","f2f4","h2h3","h2h4"},
      "king",{"e2b5"});
    for(const string first:{"b2b3","b2b4"}) {
        require(replies(top+first,true)==MoveKeys{"a4b3"});
        const string capture=top+first+"a4b3";
        require(replies(capture,false)==MoveKeys{"c2b3"});
        require(replies(capture+"c2b3",true).contains("a7b5"));
        require(replies(capture+"c2b3a7b5",false)==MoveKeys{"a3b5","e2b5"});
        const string bishop=capture+"c2b3a7b5e2b5";
        auto moves=replies(bishop,true);
        require(moves.size()==12);
        for(const string reply:{"g8f6","d5d4","f8g7","e7e5","f7e8","e7e6"})require(moves.erase(reply)==1);
        partition(bishop+"g8f6",31,{"b5a6","b5c4","b5d3","b5d7","b5e8","b5f1"},first+"_knight");
        partition(bishop+"d5d4",31,{"a1g1","b3c2","b3c3","b5a4","b5c4","b5c6","b5d3","b5d7","b5e8"},first+"_pawn");
        for(const string reply:{"f8g7","e7e5","f7e8","e7e6"})
            cout<<first<<"_white\t"<<bishop+reply<<'\n';
    }
    require(bool(cout.flush()));
} catch(const exception& e) {cerr <<e.what()<<'\n';return 1;}
