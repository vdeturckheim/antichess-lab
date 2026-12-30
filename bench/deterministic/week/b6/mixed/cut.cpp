// Generate a proof obligation for each Black reply outside the two
// prescribed paths. Check every step from the initial position twice.
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#define ANTICHESS_BITS_LIBRARY
#include "bench/deterministic/week/shortcut/bits.cpp"
#include <map>
using namespace std;
namespace {
using Keys = set<string>;
Keys need;
Keys moves(const string& k, bool black) {
    Replay h{{},{}};
    auto a = follow(k,h);
    Audit audit{};
    auto b = audit.start(k);
    audit.push(b);
    require(b.board.side[0] && b.board.side[1]);
    require(a.clock == b.quiet && a.board.side == black && b.board.turn == black);
    auto all = legal(a.board);
    Keys x,y;
    for (int i = 0; i < all.count; ++i) x.insert(Replay::uci(all.items[i]));
    for (auto m : b.moves()) y.insert(uci(m));
    require(!x.empty() && x==y);
    return x;
}
// At White decisions we need one consistent move. At Black decisions
// retain every off-path reply, even where a second move order transposes.
void followRoute(string k,const string& end,bool targetBlack) {
    bool black=false;
    while (k!=end) {
        auto all=moves(k,black);
        string step;
        for (const auto& m:all) {
            if (end.starts_with(k+m)) {
                require(step.empty());
                step=m;
            } else if (black) require(need.insert(k+m).second);
        }
        require(!step.empty());
        k+=step;
        black=!black;
    }
    require(black==targetBlack);
}
}
int main(int argc,char** argv)try {
    require(argc==2);
    const string base="xc2c4b7b5", reply=base+"c4b5", d6=reply+"d7d6", b6=d6+"b5b6";
    require(moves(base,false)==Keys{"c4b5"});
    const auto options=moves(reply,true);
    require(options.size()==20 && options.contains("d7d6"));
    require(moves(d6,false).contains("b5b6"));
    require(moves(b6,true)==Keys{"a7b6","c7b6"});
    const string ax=b6+"a7b6", cx=b6+"c7b6";
    string hole;
    require(bool(getline(cin,hole)) && cin.peek()==EOF);
    require(hole.size()==129 && hole.starts_with(ax+"d1c2") && hole.ends_with("h1a1d6d5"));
    const string plan=argv[1];
    const bool twin=plan=="b3" || plan=="b4";
    if (twin) {
        const string top=hole+"b2"+plan+"a4b3a1a2b3a2e2d1";
        followRoute(ax,top,true);
        auto replies=moves(top,true);
        require(replies.size()==24);
        // Separate counter-strategies at one open White decision. Never
        // add these to the White proof set, or discharge the parent gap.
        const string promotion=top+"a2a1k";
        auto white=moves(promotion,false);
        require(white.size()==22);
        for (const auto& m:Keys{"a3b1","a3c4","d1e2","d2c1","d2c2","d2e1","d2e2"}) {
            require(white.erase(m)==1);
            cout<<"candidate\t"<<promotion+m<<'\n';
        }
        for (const auto& m:white) cout<<"refuted\t"<<promotion+m<<'\n';
        const Keys closed={"a2a1n","a2a1b","a2a1r","a2a1q","c6e5","c6d4",
                           "c6b4","c6a5","c6a7","h6h5","e7e6","e7e5","f8g7","g8f6"};
        for (const auto& m:closed) {
            require(replies.erase(m)==1);
            require(need.insert(top+m).second);
        }
        for (const auto& m:replies) {
            moves(top+m,false);
            cout<<"gap\t"<<top+m<<'\n';
        }
    }
    if (!twin) {
        if (plan!="original") {
            const map<string,string> king={{"c1","d2c1"},{"d1","d2d1"},{"e1","d2e1"}};
            hole=hole.substr(0,89)+"g1f3g7g5f3g5h7h6g5f7e8f7"+king.at(plan)+"a5a4b2b3a4b3";
        }
        followRoute(ax,hole,false);
        moves(hole,false);
        cout<<"gap\t"<<hole<<'\n';
    }
    const string last=cx+"g2g4c8g4f2f3g4f3g1f3";
    followRoute(cx,last,true);
    auto responses=moves(last,true);
    require(responses.size()==21);
    const Keys pending={"b8d7","e8d7","f7f6","g7g5"};
    for (const auto& m:pending) {
        require(responses.erase(m)==1);
        moves(last+m,false);
        cout<<"gap\t"<<last+m<<'\n';
    }
    for(const auto& m:responses)require(need.insert(last+m).second);
    for(const auto& key:need)cout<<"proof\t"<<key<<'\n';
    require(bool(cout.flush()));
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
