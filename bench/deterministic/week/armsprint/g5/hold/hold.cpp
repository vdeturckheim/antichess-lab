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

// Under stalemate every non-pawn must have a friendly unit at every
// immediate destination. Include every possible subset of our allowances.
using Mask=uint64_t;
Mask bitAt(int x){return Mask(1)<<x;}
Mask need[4][64]{},light=0;
size_t visits=0;
enum Piece { R,N,B,K };
const int start[4]={24,11,12,51}; // a4 d2 e2 d7
void frozen(int rook,int knight,int kingOrQueen,int pawns,Mask own,Mask req,Mask block,Mask attack) {
    ++visits;
    if ((block & (attack|own)) != 0) return;
    req &= ~own;
    ensure(req!=0);  // an immobilized arrangement would invalidate the bound
    if (popcount(req)>rook+knight+kingOrQueen+popcount(unsigned(pawns))) return;
#ifdef USE_BITS
    int x=63-countl_zero(req);
#else
    int x=countr_zero(req);
#endif
    for(int i=0;i<4;i++){
        int native=i==R ? rook : i==N ? knight : i==K ? kingOrQueen : 0;
        auto place=[&](int fileBit){
            auto m=need[i][x];
            frozen(rook-(fileBit==0&&i==R),knight-(fileBit==0&&i==N),kingOrQueen-(fileBit==0&&i==K),
                   pawns^fileBit,own|bitAt(x),req|m,block,attack|m);
        };
        // Using a native before a promotion leaves at least as much freedom
        // when choosing later pieces. Q and K have identical minimum blockers.
        if(native) place(0);
        else for(int f=1;f<=8;f*=2) if(pawns&f) place(f);
    }
    if (x/8==7) return;
    // A pawn cannot change files without taking the last Black piece.
    for(int i=0;i<4;i++) if((pawns&(1<<i))&&x%8==start[i]%8&&x>=start[i]){
        auto step=bitAt(x+8);
        auto takes=(x%8 ? bitAt(x+7):0) | (x%8<7 ? bitAt(x+9):0);
        auto rest=pawns^(1<<i);
        frozen(rook,knight,kingOrQueen,rest,own|bitAt(x),req|step,block,attack|takes);
        if(!block&&(step&light))
            frozen(rook,knight,kingOrQueen,rest,own|bitAt(x),req,step,attack|takes);
    }
}
void lemma(){
    for(int x=0;x<64;++x){
        if((x%8+x/8)%2)light|=bitAt(x);
        for(int y=0;y<64;++y) if(x!=y){
            int a=abs(x%8-y%8), b=abs(x/8-y/8);
#ifdef USE_BITS
            int d=a*a+b*b;
            if (d==1)need[R][x]|=bitAt(y);
            if (d==2)need[B][x]|=bitAt(y);
            if (d==5)need[N][x]|=bitAt(y);
            if (d<=2)need[K][x]|=bitAt(y);
#else
            if (a+b==1)need[R][x]|=bitAt(y);
            if (a==b&&a==1)need[B][x]|=bitAt(y);
            if (a*b==2)need[N][x]|=bitAt(y);
            if (max(a,b)==1)need[K][x]|=bitAt(y);
#endif
        }
    }
    for(int x=0;x<64;++x) if(!(light&bitAt(x)))
        frozen(1,2,1,15,bitAt(x),need[B][x],0,need[B][x]);
    cerr<<"blocker visits "<<visits<<'\n';
}
const string root="xc2c4b7b5c4b5d7d6a2a4b8c6b5c6g8h6g2g4h6g4d1c2g4f2c2h7h8h7e1f2h7h2h1h2g7g5h2h4g5h4f1h3c8h3g1h3d8b8h3g5b8b2c1b2";
const string stem=root+"e8d8g5f7d8d7c6d7f8g7b2g7a8f8g7f8c7c6";
const string one=stem+"f8e7c6c5e7d6h4h3d6c5h3h2c5a7h2h1b";
const string two=stem+"f7d6e7d6f8d6c6c5d6c5h4h3c5a7h3h2";
set<string> known;
int safe=0,win=0;
void endpoint(const View& v,const string& k){
    ensure(!v.black && !v.moves.empty());
    int n=0,r=0,q=0,b=0,p=0,e=0;
    for (int i=0;i<64;i++){
        switch(v.board[i]){
        case '.':break;
        case 'b':ensure(light&bitAt(i));++e;break;
        case 'B':ensure(!(light&bitAt(i)));++b;break;
        case 'K':case 'Q':++q;break;
        case 'N':++n;break;
        case 'R':++r;break;
        case 'P': {
            bool match=false;
            for(int a=0;a<4;++a) if(i%8==start[a]%8&&i>=start[a]&&i<56&&!(p&(1<<a))){
                // The advanced d-pawn and the d2 pawn can occupy two d-squares.
                match=true;
                p|=1<<a;
                break;
            }
            ensure(match);
            break;
        }
        default:ensure(false);
        }
    }
    ensure(e==1&&b>=1&&max(0,r-1)+max(0,n-2)+max(0,q-1)+b-1+popcount(unsigned(p))<=4);
    ++safe;
    cout<<k<<"\tmaterial\n";
}
void walk(const string& k){
    auto v=view(k);
    if(known.erase(k)){
        ensure(v.black);
        cout<<k<<"\tchecked\n";
        return;
    }
    if(k==one || (k.starts_with(two)&&k.ends_with("h2h1b"))){
        endpoint(v,k);
        return;
    }
    if(k==two+"f2g1h2g1ba7g1"){
        ensure(v.black&&v.moves.empty());
        ++win;
        cout<<k<<"\tterminal\n";
        return;
    }
    ensure(!v.moves.empty()&&k.size()<two.size()+14);
    if(!v.black){
        for(const auto& move:v.moves)walk(k+move);
        return;
    }
    string chosen;
    if(one.starts_with(k))chosen=one.substr(k.size(),4+(k.size()+5==one.size()));
    else if(two.starts_with(k))chosen=two.substr(k.size(),4);
    else if(k.starts_with(two))chosen=k==two+"f2g1" ? "h2g1b":"h2h1b";
    ensure(find(v.moves.begin(),v.moves.end(),chosen)!=v.moves.end());
    walk(k+chosen);
}
void run(){
    lemma();
    string k;
    while(cin>>k)ensure(k.starts_with(root)&&known.insert(k).second);
    ensure(cin.eof()&&known.size()==5);
    walk(root);
    ensure(known.empty()&&win==1&&safe==26);
}
}
int main()try{material::run();}catch(const exception& ex){cerr<<ex.what()<<'\n';return 1;}
