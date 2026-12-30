// Back up before a king promotion. An optional filter also checks other
// promotions with forced captures. This gives no unconditional White win.
#define LAYER_LIBRARY
#include "layer.cpp"
#include "bridge/wdl_filter.hpp"
namespace {
const bool king_only=getenv("KING_ONLY"), optimistic=getenv("CREDIT_MISS");
constexpr unsigned sizeP=64u*64*pairs;
unique_ptr<uint8_t[]> U[32],V[32];
unsigned indexP(unsigned k,unsigned n,unsigned h){return (k*pairs+n)*64+h;}
unsigned indexP(const Board& b){
    return indexP(low(b.side[0]&b.pieces[King]),two(b.pieces[Knight]),low(b.side[1]&b.pieces[King]));
}
unsigned layer(const Board& b){
    auto x=b.pieces[Pawn]&~pawns;
    require(popcount(x)==1&&low(x)<=31);
    return low(x);
}
bool favorable(const Board& b){
    if(popcount(b.side[0]|b.side[1])<7){
        int x=wdl_filter::query(b);
        if(!x){++missing;return optimistic;}
        return x==(b.turn?-1:1);
    }
    if(b.pieces[Pawn]==pawns)return won((b.turn?B:W)[addr(b)]);
    auto p=layer(b);
    require(U[p]!=nullptr);
    return won((b.turn?V:U)[p][indexP(b)]);
}
bool dominated(const Board& b){
    MoveBuffer<MaxMoves> ms;
    expand(b,tables,ms);
    if(!ms.count||!(b.side[1]&bit(ms.moves[0].to)))return false;
    for(int j=0;j<ms.count;++j){
        auto q=b.after(ms.moves[j]);
        auto x=wdl_filter::query(q);
        if(!x||x==-1)return false;
    }
    return true;
}
unsigned denied=0;
void build(int p) {
    auto& u=U[p];auto& v=V[p];
    u=make_unique<uint8_t[]>(sizeP);
    v=make_unique<uint8_t[]>(sizeP);
    qw.clear();qb.clear();
    uint64_t placements=0;
    auto locked=pawns|bit(p);
    for(int k=0;k<64;++k){
        if(bit(k)&locked)continue;
        for(int n=0;n<pairs;++n){
            if((bit(k)|locked)&pairMask[n])continue;
            auto white=wp|bit(k)|pairMask[n],wa=king[k]|attN[n]|whitePawns;
            for(int h=0;h<64;++h){
                if(bit(h)&(white|locked))continue;
                auto black=bp|bit(p)|bit(h),ba=king[h]|blackPawns;
                if(p%8)ba|=bit(p-9);
                if(p%8<7)ba|=bit(p-7);
                unsigned i=indexP(k,n,h);
                ++placements;
                auto board=[&](int turn){
                    Board b{};
                    b.turn=turn;b.ep=-1;b.side[0]=white;b.side[1]=black;
                    b.pieces[King]=bit(k)|bit(h);b.pieces[Knight]=pairMask[n];
                    b.pieces[Pawn]=locked;return b;
                };
                auto take=[&](int turn){
                    Board b=board(turn);
                    MoveBuffer<MaxMoves> ms;
                    expand(b,tables,ms);
                    require(ms.count>0);
                    for(int j=0;j<ms.count;++j){
                        auto m=ms.moves[j];require(b.side[1-turn]&bit(m.to));
                        if(favorable(b.after(m))==!turn)return !turn;
                    }
                    return bool(turn);
                };
                if(wa&black)u[i]=take(0)?1:255;
                else if(!((king[k]|attN[n])&~white))u[i]=1;
                if(u[i]==1)qw.push_back(i);
                if(ba&white)v[i]=take(1)?1:255;
                else{
                    auto replies=popcount(king[h]&~black);
                    bool pushable=(bit(p-8)&(white|black))==0;
                    bool good=true;
                    if(pushable){
                        if(p<16){
                            good=won(W[addr(k,n,loc[h][p-8])]);
                            if(good&&!king_only&&p==14){
                               auto q=board(1);q.turn=0;
                               q.side[1]^=bit(p)|bit(p-8);q.pieces[Pawn]^=bit(p);
                               for(int t:{Queen,Rook,Bishop,Knight}){
                                  q.pieces[t]^=bit(p-8);
                                  if(dominated(q)){++denied;good=false;break;}
                                  q.pieces[t]^=bit(p-8);
                               }
                            }
                        }
                        else good=won(U[p-8][i]);
                    }
                    v[i]=(!good||(!replies&&!pushable))?255:(replies?128+replies:1);
                }
                if(v[i]==1)qb.push_back(i);
            }
        }
    }
    vector<unsigned> nw,nb;
    uint64_t winW=0,winB=0;
    unsigned depth=0;
    for(unsigned d=2;d<=cap && (!qw.empty()||!qb.empty());++d){
        depth=d-1;
        winW+=qw.size();winB+=qb.size();
        nw.clear();nb.clear();
        for(auto ix:qw){
            auto k=ix/(pairs*64),n=(ix/64)%pairs,h=ix%64;
            auto free=~(locked|bit(k)|bit(h)|pairMask[n]);
            for(Bits x=king[h]&free;x;x&=x-1){
                auto old=indexP(k,n,low(x));
                auto& z=v[old];
                if(z>128&&z!=255&&--z==128){z=d;nb.push_back(old);}
            }
        }
        for(auto ix:qb){
            auto k=ix/(pairs*64),n=(ix/64)%pairs,h=ix%64;
            auto free=~(locked|bit(k)|bit(h)|pairMask[n]);
            auto reach=[&](auto j){if(!u[j]){u[j]=d;nw.push_back(j);}};
            for(Bits x=king[k]&free;x;x&=x-1)reach(indexP(low(x),n,h));
            for(auto j:{first[n],last[n]}){
                auto other=first[n]^last[n]^j;
                for(Bits x=knight[j]&free;x;x&=x-1)reach(indexP(k,loc[other][low(x)],h));
            }
        }
        qw.swap(nw);qb.swap(nb);
    }
    require(qw.empty()&&qb.empty());
    cerr<<p<<' '<<placements<<' '<<winW<<' '<<winB<<' '<<depth<<' '<<missing<<' '<<denied<<' '<<secs()<<'\n';
}
void restore(string path){
    ifstream f(path,ios::binary);
    for(int p:{14,15,22,23,30}){
        U[p]=make_unique<uint8_t[]>(sizeP);V[p]=make_unique<uint8_t[]>(sizeP);
        f.read((char*)U[p].get(),sizeP);
        f.read((char*)V[p].get(),sizeP);
    }
    require(bool(f));
}
void show(const Board& b,string key){
    MoveBuffer<MaxMoves> m;
    expand(b,tables,m);
    for(int i=0;i<m.count;++i){
        auto move=m.moves[i];
        if(move.promotion&&move.promotion!=King&&!(bit(move.to)&b.side[!b.turn]))continue;
        auto q=b.after(move);
        bool ok=favorable(q);
        if(ok==!b.turn){
            cout<<key<<uci(move)<<' '<<ok;
            if(popcount(q.side[0]|q.side[1])==7&&q.pieces[Pawn]!=pawns)
                cout<<' '<<int((q.turn?V:U)[layer(q)][indexP(q)]);
            cout<<'\n';
        }
    }
}
}
#ifndef RUNUP_LIBRARY
int main(int argc,char**argv)try{
    require(argc==3);
    initialize();
    require(load_tables()!=0);
    ifstream f(argv[1],ios::binary);
    f.read((char*)W.get(),cells);f.read((char*)B.get(),cells);
    require(bool(f));
    if(getenv("BUILD_RUNUP")){
        ofstream out(argv[2],ios::binary);
        for(int p:{14,15,22,23,30}){
            build(p);
            out.write((const char*)U[p].get(),sizeP);
            out.write((const char*)V[p].get(),sizeP);
            require(bool(out));
        }
    }else restore(argv[2]);
    for(string key;cin>>key;){
        auto b=Audit{{},{}}.start(key).board;
        cout<<key<<" root "<<favorable(b)<<'\n';show(b,key);
    }
    return !cout;
}catch(exception& e){cerr<<e.what()<<'\n';return 1;}

#endif
