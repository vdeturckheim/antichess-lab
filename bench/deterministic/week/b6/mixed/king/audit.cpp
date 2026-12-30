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
void checkSet(const string& pos,int n,const MoveKeys& missing,const string& label) {
    auto all=replies(pos,false);
    require(int(all.size())==n);
    for(auto& m:missing) {
        require(all.erase(m)==1);
        cout<<label<<"_open\t"<<pos+m<<'\n';
    }
    for(auto& m:all)cout<<label<<"_black\t"<<pos+m<<'\n';
}
int main(int argc,char**argv) try {
    require(argc==2);
    string base;
    require(bool(getline(cin,base)) && cin.peek()==EOF);
    require(base.size()==129 && base.starts_with("xc2c4b7b5c4b5d7d6b5b6a7b6d1c2") &&
            base.ends_with("h1a1d6d5"));
    const string mode=argv[1];
    if(mode=="a7") {
        auto parent=base+"d2c2c6a7";
        checkSet(parent,33,{"b2b3","b2b4","c2b3"},"a7");
        for(const string m:{"b2b3","b2b4","c2b3"}) {
            require(replies(parent+m,true)==MoveKeys{"a4b3"});
            if(m!="c2b3")require(replies(parent+m+"a4b3",false)==MoveKeys{"c2b3"});
            cout<<"capture\t"<<parent+m+"a4b3"<<'\n';
        }
        for(const string first:{"b2b3","b2b4"}) {
            const string twin=parent+first+"a4b3c2b3";
            auto opts=replies(twin,true);
            require(opts.size()==15 && opts.contains("a7b5") && opts.contains("d5d4"));
            checkSet(twin+"a7b5",2,{"e2b5"},first+"_nb5");
            checkSet(twin+"d5d4",32,{"b3c2","b3c3","a1g1"},first+"_d4");
        }
    } else {
        require(mode=="b3" || mode=="b4");
        const string promoted=base+"b2"+mode+"a4b3a1a2b3a2e2d1a2a1k";
        require(replies(promoted,false).contains("d1e2"));
        const string be2=promoted+"d1e2";
        cout<<"be2\t"<<be2<<'\n';
        require(replies(be2,true).contains("a1b1"));
        require(replies(be2+"a1b1",false)==MoveKeys{"a3b1"});
        require(replies(be2+"a1b1a3b1",true).contains("f8g7"));
        const string bg7=be2+"a1b1a3b1f8g7";
        checkSet(bg7,22,{"e2c4"},"bg7");
        require(replies(bg7+"e2c4",true)==MoveKeys{"d5c4"});
        checkSet(bg7+"e2c4d5c4",14,
                 {"d2c1","d2c2","d2c3","d2d3","d2e2","f2f3","f2f4","h2h3"},"dc4");
    }
    require(bool(cout.flush()));
} catch(const exception& e) {cerr <<e.what()<<'\n';return 1;}
