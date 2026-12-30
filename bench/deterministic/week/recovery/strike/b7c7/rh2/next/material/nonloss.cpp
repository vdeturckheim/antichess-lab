// A bound only. This checker never returns a win or a draw for the root.
// Compile once for each independent rules engine. The supplied keys must
// be the exact Black wins already checked by replay.sh.
#ifdef USE_BITS
#define ANTICHESS_BITS_LIBRARY
#include "bench/deterministic/week/shortcut/bits.cpp"
#else
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#endif
#include <array>
#include <bit>
#include <set>
#include <string>
using namespace std;

namespace material {
void ensure(bool b) {
    if (!b) throw runtime_error("unverified non-loss");
}

struct View {
    string board=string(64,'.');
    bool black=false;
    vector<string> moves;
};

View view(const string& key) {
    View v;
#ifdef USE_BITS
    Audit a{{},{}};
    auto s=a.start(key);
    auto& b=s.board;
    v.black=b.turn;
    for (int i=0;i<64;++i)
        for (int k=1;k<=6;++k)
            if (b.pieces[k] & anti::bit(i))
                v.board[i]=(b.side[1]&anti::bit(i) ? " pnbrqk" : " PNBRQK")[k];
    for (auto m:s.moves()) v.moves.push_back(uci(m));
#else
    Replay r{{},{}};
    auto s=follow(key,r);
    auto& b=s.board;
    v.black=b.side;
    for (int i=0;i<64;++i)
        if (auto pc=b.squares[i])
            v.board[i]=(color(pc) ? " pnbrqk" : " PNBRQK")[kind(pc)];
    auto list=legal(b);
    for (int i=0;i<list.count;++i) v.moves.push_back(Replay::uci(list.items[i]));
#endif
    sort(v.moves.begin(),v.moves.end());
    return v;
}

using Mask=uint64_t;
Mask square(int x) { return Mask(1)<<x; }
Mask needs[128][64]{};
int visits=0;
// Immobilizing a non-pawn requires friendly blockers on all its
// adjacent ray squares or jump destinations. An enemy occupant gives
// a capture. We even permit any pawn on a2..a7 to be immobile for free.
void frozen(string unused, Mask own, Mask required) {
    ++visits;
    required &= ~own;
    ensure(required!=0); // A self-blocked subset would defeat this argument.
    if (popcount(required)>int(unused.size())) return;
#ifdef USE_BITS
    int x=63-countl_zero(required);
#else
    int x=countr_zero(required);
#endif
    for (size_t i=0;i<unused.size();++i) {
        if (unused[i]=='P' && (x%8 || x/8==0 || x/8==7)) continue;
        frozen(unused.substr(0,i)+unused.substr(i+1),own|square(x),
               required|needs[int(unused[i])][x]);
    }
}
void lemma() {
    for (int a=0;a<64;++a) for (int z=0;z<64;++z) if (a!=z) {
        int x=abs(a%8-z%8), y=abs(a/8-z/8);
#ifdef USE_BITS
        if (x*x+y*y==1) needs['R'][a]|=square(z);
        if (x*x+y*y==2) needs['B'][a]|=square(z);
        if (x*x+y*y==5) needs['N'][a]|=square(z);
        if (x*x+y*y<=2) needs['Q'][a]|=square(z),needs['K'][a]|=square(z);
#else
        if (x+y==1) needs['R'][a]|=square(z);
        if (x==1 && y==1) needs['B'][a]|=square(z);
        if ((x==1 && y==2) || (x==2 && y==1)) needs['N'][a]|=square(z);
        if (max(x,y)==1) needs['Q'][a]|=square(z),needs['K'][a]|=square(z);
#endif
    }
    for (char p:string("PKQRBN"))
        for (int i=0;i<64;++i)
            frozen(string("QRBN")+p,square(i),needs['B'][i]);
    cerr<<"Blocker tests "<<visits<<'\n';
}

set<string> known;
const string rh2="xc2c4b8c6d1b3c6b4b3b4d7d5c4d5d8d5b4b7d5g2b7a8g2h2a8c8h2f2e1f2g7g5h1h7h8h7c8e8h7h2";
string root=rh2+"e8e7";
string spine=root+"h2f2e7f8f2e2f8g8e2d2g8f7d2b2f7c7b2b1a1b1g5g4c7a7g4g3";
// The two 12.Qxg8 routes only converge after the full histories diverge.
// Replay them separately, including every earlier side branch.
size_t selectRoute(string_view route) {
    if (route == "e7") return 13;
    if (route == "f7") {
        root=rh2+"e8f7h2f2f7g8";
        spine=root+"f2e2g8f8e2d2f8e7d2b2e7c7b2b1a1b1g5g4c7a7g4g3";
    } else {
        ensure(route == "f8");
        root=rh2+"e8f8h2f2f8g8";
        spine=root+"f2e2g8f7e2d2f7e7d2b2e7c7b2b1a1b1g5g4c7a7g4g3";
    }
    return 10;
}
int shade(int x) {return (x%8+x/8)%2;}

void walk(const string& k) {
    ensure(k.size()<=spine.size()+20);
    auto v=view(k);
    cout<<k<<'\t'<<v.black<<'\t'<<v.board<<'\t';
    for (const auto& m:v.moves) cout<<m<<' ';
    cout<<'\n';
    if (known.erase(k)) {
        ensure(v.black);
        cout<<"win\n";
        return;
    }
    string black, white;
    for (char c:v.board) {
        if (c>='a' && c<='z') black+=c;
        if (c>='A' && c<='Z') white+=c;
    }
    ensure(!white.empty());
    if (black.empty() || v.moves.empty()) {
        ensure(v.black);
        cout<<"terminal\n";
        return;
    }
    if (black=="b") {
        // The pawn cannot change files without taking the last Black
        // piece. At a later promotion the blocker lemma covers all five
        // possible new pieces. Nothing can capture the opposite bishop.
        int enemy=shade(int(v.board.find('b')));
        bool opposite=false;
        string available="QRBBNP";
        for (int i=0;i<64;++i) if (char c=v.board[i];c!='.' && c!='b') {
            auto at=available.find(c);
            ensure(at!=string::npos);
            available.erase(at,1);
            if (c=='B' && shade(i)!=enemy) opposite=true;
            if (c=='P') ensure(i%8==0 && i/8>0 && i/8<7);
        }
        ensure(opposite);
        cout<<"bishop\n";
        return;
    }
    if (!v.black) {
        for (const auto& m:v.moves) walk(k+m);
        return;
    }
    if (k.size()<spine.size()) {
        ensure(spine.starts_with(k));
        auto m=spine.substr(k.size(),4);
        ensure(find(v.moves.begin(),v.moves.end(),m)!=v.moves.end());
        walk(k+m);
    } else {
        ensure(black=="p");
        for (const auto& m:v.moves) if (m.size()==4 || m.ends_with('b')) {
            walk(k+m);
            return;
        }
        throw runtime_error("no supported Black action");
    }
}
}
int main(int argc,char **argv) try {
    material::ensure(argc==1 || argc==2);
    const auto count=material::selectRoute(argc==2 ? argv[1] : "e7");
    string k;
    while (getline(cin,k)) material::ensure(material::known.insert(k).second);
    material::ensure(cin.eof() && !cin.bad() && material::known.size()==count);
    material::lemma();
    material::walk(material::root);
    material::ensure(material::known.empty() && cout.flush());
} catch (const exception& e) {
    cerr<<e.what()<<'\n';
    return 1;
}
