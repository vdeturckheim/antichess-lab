// Candidate creation only. A position outside the lower bound has no assigned value.
// e4 and e5 are permanently locked until a capture, so an exact retrograde
// search can stop on each first capture and ask an external six-piece hint.
#define ANTICHESS_BITS_LIBRARY
#include "shortcut/bits.cpp"
#include <chrono>
#include <fstream>
#include <unordered_set>
#include <array>
#include <memory>
using namespace std;
using namespace anti;
extern "C" size_t load_tables();
extern "C" int probe(const uint8_t*,int,int);
namespace {
constexpr int pairs=2016;
constexpr unsigned cells=64*pairs*pairs;
constexpr Bits wp=1ULL<<28,bp=1ULL<<36,pawns=wp|bp;
constexpr Bits whitePawns=(1ULL<<35)|(1ULL<<37);
constexpr Bits blackPawns=(1ULL<<27)|(1ULL<<29);
constexpr unsigned cap=99;
unsigned loc[64][64],first[pairs],last[pairs];
Bits king[64],knight[64],pairMask[pairs],attK[pairs],attN[pairs];
uint64_t seen=0,queries=0,hit=0,missing=0;
const auto begun=chrono::steady_clock::now();
double secs(){return chrono::duration<double>(chrono::steady_clock::now()-begun).count();}
void initialize(){
    unsigned n=0;
    for(int i=0;i<64;++i){
        king[i]=tables.attacks[King][i];
        knight[i]=tables.attacks[Knight][i];
        for(int j=0;j<i;++j){
            loc[i][j]=loc[j][i]=n;
            first[n]=j;last[n]=i;
            pairMask[n]=bit(i)|bit(j);
            attK[n]=king[i]|king[j];
            attN[n]=knight[i]|knight[j];
            ++n;
        }
    }
    require(n==pairs);
}
unsigned two(Bits a){
    require(__builtin_popcountll(a)==2);
    return loc[low(a)][low(a&(a-1))];
}
unsigned addr(unsigned k,unsigned n,unsigned b){return (k*pairs+n)*pairs+b;}
unsigned addr(const Board& b){
    require(b.pieces[Pawn]==pawns && (b.side[0]&wp) && (b.side[1]&bp) && b.ep==-1);
    require(__builtin_popcountll(b.side[0])==4 && __builtin_popcountll(b.side[1])==3);
    require((b.pieces[King]&b.side[0])!=0 && (b.pieces[Knight]&b.side[1])==0);
    return addr(low(b.side[0]&b.pieces[King]),two(b.pieces[Knight]),two(b.side[1]&b.pieces[King]));
}
Board make(unsigned k,unsigned n,unsigned h,int turn) {
    Board b{};
    b.ep=-1;b.turn=turn;
    b.side[0]=wp|bit(k)|pairMask[n];b.side[1]=bp|pairMask[h];
    b.pieces[Pawn]=pawns;b.pieces[King]=bit(k)|pairMask[h];b.pieces[Knight]=pairMask[n];
    return b;
}
// An evicted entry merely forces another table lookup. All six pieces and the
// side to move are checked on every hit. En passant cannot follow a capture here.
constexpr unsigned cbits=25;
auto cache=make_unique<uint64_t[]>(1u<<cbits);
bool hint(const Board& b) {
    ++queries;
    uint64_t v=2+b.turn;
    for(int p: {1,2,6})for(Bits x=b.pieces[p];x;x&=x-1){
        int i=low(x);
        v=(v<<10)|(p<<7)|((b.side[1]&bit(i))?64:0)|i;
    }
    auto &entry=cache[((v^(v>>21))*0x9e3779b97f4a7c15ULL)>>(64-cbits)];
    if((entry>>2)==v){++hit;return entry&1;}
    uint8_t sq[64]{};
    for(int p: {1,2,6})for(Bits x=b.pieces[p];x;x&=x-1){
        int i=low(x);sq[i]=p+((b.side[1]&bit(i))?8:0);
    }
    int t=probe(sq,b.turn,-1);
    missing+=t==0;
    bool yes=t==(b.turn?-1:1);
    entry=(v<<2)|yes;
    return yes;
}
bool captures(const Board& b){
    MoveBuffer<MaxMoves> ms;
    expand(b,tables,ms);
    require(ms.count>0);
    for(int i=0;i<ms.count;++i){
        auto m=ms.moves[i];
        require(bool(b.side[1-b.turn]&bit(m.to)));
        bool ok=hint(b.after(m));
        if(ok==!b.turn)return ok;
    }
    return b.turn;
}
// White needs one move and Black must have every option covered. Byte labels
// 1..99 are ranks to the first capture, 0 is pending White and 128+n is
// pending Black with n unaccounted replies. 255 is never promoted.
auto W=make_unique<uint8_t[]>(cells),B=make_unique<uint8_t[]>(cells);
vector<unsigned> qw,qb;
void seed(){
    qw.reserve(35000000);qb.reserve(35000000);
    for(unsigned k=0;k<64;++k){
        if(bit(k)&pawns)continue;
        for(unsigned n=0;n<pairs;++n){
            if((bit(k)|pawns)&pairMask[n])continue;
            const Bits w=wp|bit(k)|pairMask[n],wa=king[k]|attN[n]|whitePawns;
            for(unsigned h=0;h<pairs;++h){
                if(pairMask[h]&(w|bp))continue;
                const Bits b=bp|pairMask[h],ba=attK[h]|blackPawns;
                auto ix=addr(k,n,h);
                ++seen;
                bool cw=wa&b,cb=ba&w;
                if(cw){
                    if(captures(make(k,n,h,0))){W[ix]=1;qw.push_back(ix);}
                    else W[ix]=255;
                }else if(!((king[k]|attN[n])&~w)){
                    W[ix]=1;qw.push_back(ix);
                }
                if(cb){
                    if(captures(make(k,n,h,1))){B[ix]=1;qb.push_back(ix);}
                    else B[ix]=255;
                }else{
                    auto moves=__builtin_popcountll(king[first[h]]&~b)+__builtin_popcountll(king[last[h]]&~b);
                    B[ix]=moves?128+moves:255;
                }
            }
        }
        if(k%4==3)cerr<<"seed "<<k+1<<' '<<seen<<' '<<queries<<' '<<hit<<' '<<missing<<' '<<secs()<<'\n';
    }
}
void climb(){
    vector<unsigned> nw,nb;
    for(unsigned d=2;d<=cap && (!qw.empty()||!qb.empty());++d){
        cerr<<"rank "<<d-1<<' '<<qw.size()<<' '<<qb.size()<<' '<<secs()<<'\n';
        nw.clear();nb.clear();
        for(auto ix:qw){
            unsigned k=ix/(pairs*pairs),n=(ix/pairs)%pairs,h=ix%pairs;
            Bits free=~(pawns|bit(k)|pairMask[n]|pairMask[h]);
            for(unsigned j: {first[h],last[h]}){
                auto other=first[h]^last[h]^j;
                for(Bits x=king[j]&free;x;x&=x-1){
                    auto old=addr(k,n,loc[other][low(x)]);
                    auto &v=B[old];
                    if(v>128 && v!=255 && --v==128){v=d;nb.push_back(old);}
                }
            }
        }
        for(auto ix:qb){
            unsigned k=ix/(pairs*pairs),n=(ix/pairs)%pairs,h=ix%pairs;
            Bits free=~(pawns|bit(k)|pairMask[n]|pairMask[h]);
            auto reach=[&](unsigned old){if(!W[old]){W[old]=d;nw.push_back(old);}};
            for(Bits x=king[k]&free;x;x&=x-1)reach(addr(low(x),n,h));
            for(unsigned j: {first[n],last[n]}){
                auto other=first[n]^last[n]^j;
                for(Bits x=knight[j]&free;x;x&=x-1)reach(addr(k,loc[other][low(x)],h));
            }
        }
        nw.swap(qw);nb.swap(qb);
    }
}
bool won(uint8_t t){return t>0&&t<=cap;}
struct Emit{
    unordered_set<unsigned> visited;
    ofstream out;
    explicit Emit(string name):out(name){}
    void visit(const Board& b,const string& path){
        auto ix=addr(b),id=ix*2+b.turn;
        if(!visited.insert(id).second)return;
        unsigned rank=b.turn?B[ix]:W[ix];
        require(won(rank));
        MoveBuffer<MaxMoves> list;
        expand(b,tables,list);
        if(list.count==0){require(!b.turn);out<<path<<'\n';return;}
        require(list.count>0);
        bool took=false;
        for(int i=0;i<list.count;++i){
            auto m=list.moves[i];auto next=b.after(m);
            const bool capture=b.side[1-b.turn]&bit(m.to);
            if(capture){
                if(!hint(next)){require(!b.turn);continue;}
                out<<path<<uci(m)<<'\n';
            }else{
                unsigned nr=b.turn?W[addr(next)]:B[addr(next)];
                if(!won(nr)||nr>=rank){require(!b.turn);continue;}
                visit(next,path+uci(m));
            }
            took=true;
            if(!b.turn)break;
        }
        require(took);
    }
};
}
#ifndef LAYER_LIBRARY
int main(int argc,char**argv)try{
    require(argc==2);
    initialize();
    require(load_tables()!=0);
    vector<string> queries;
    for(string key;cin>>key;){
        auto b=Audit{{},{}}.start(key).board;
        (void)addr(b);
        queries.push_back(key);
    }
    require(!queries.empty());
    seed();climb();
    require(qw.empty()&&qb.empty()&&seen==194130060);
    if(getenv("SAVE_CUT")){
        ofstream f(getenv("SAVE_CUT"),ios::binary);
        f.write((const char*)W.get(),cells);
        f.write((const char*)B.get(),cells);
        require(bool(f.flush()));
    }
    unsigned n=0;
    for(auto& key:queries){
        auto b=Audit{{},{}}.start(key).board;
        auto i=addr(b);
        unsigned d=b.turn?B[i]:W[i];
        string output=string(argv[1])+to_string(++n)+".plan";
        if(won(d)){Emit s(output);s.visit(b,key);require(bool(s.out));}
        cout<<n<<'\t'<<(won(d)?d:0)<<'\t'<<key<<'\n';
    }
    return !cout;
}catch(exception& e){cerr<<e.what()<<'\n';return 1;}

#endif
