#include "shuttle.hpp"
#include "src/fen.hpp"
#include <cstdint>
#include <iostream>
#include <stdexcept>
#include <algorithm>
#ifdef CHECK_WDL
#include "wdl_filter.hpp"
#endif
using namespace anti;
using std::uint64_t;
namespace {
void check(bool b) { if(!b) throw std::runtime_error("invariant check failed"); }
struct Stats {
    uint64_t inputs{}, accepted{}, ownerMoves{}, captures{}, returns{}, labels{}, otherWins{};
    void print(const char* name) const {
        std::cout<<name<<'\t'<<inputs<<'\t'<<accepted<<'\t'<<ownerMoves<<'\t'
                 <<captures<<'\t'<<returns<<'\t'<<labels<<'\t'<<otherWins<<'\n';
    }
};
// Independent characterization from the array representation.
int parity(int s){return (s%8+s/8)&1;}
bool oracle(Position b,int side) {
    if (b.ep>=0) return false;
    int c=-1;
    for(int i=0;i<64;i++) if (b.squares[i]==(Bishop|(side<<3))) c=parity(i);
    if(c<0)return false;
    for(int i=0;i<64;i++){
        if (auto pc=b.squares[i]) {
            if(color(pc)==side) {
                if(parity(i)!=c || (kind(pc)!=Pawn && kind(pc)!=Bishop))return false;
                if(kind(pc)==Pawn) {
                    int j=i+(side?-8:8);
                    if(j<0 || j>=64 || b.squares[j]!=(Pawn|((side^1)<<3)))return false;
                }
            } else if(kind(pc)==Knight ? parity(i)!=c :
                      (kind(pc)!=Bishop && kind(pc)!=Pawn) || parity(i)==c)return false;
        }
    }
    for (int i=0;i<2;i++) {
        b.side=i;
        auto moves=legal(b);
        bool ok=false;
        for(int j=0;j<moves.count;j++) {
            auto m=moves.items[j];
            if (i==side && kind(b.squares[m.from])!=Bishop)return false;
            if (i!=side && b.squares[m.to])return false;
            ok|=kind(b.squares[m.from])==Bishop;
        }
        if(!ok)return false;
    }
    return true;
}
void inspect(Stats& s,Position b,int owner){
    ++s.inputs;
    bool applies=shuttle::denied(Board(b),owner);
    check(applies==oracle(b,owner));
    if(!applies)return;
    ++s.accepted;
#ifdef CHECK_WDL
    int v=wdl_filter::query(Board(b));
    if(v) {
        ++s.labels;
        int winning=b.side==owner ? 1 : -1;
        check(v!=winning);
        s.otherWins+=v==-winning;
    }
#endif
    auto options=legal(b);
    check(options.count>0);
    if (b.side==owner) {
        for(int i=0;i<options.count;i++) {
            Move m=options.items[i];
            check(kind(b.squares[m.from])==Bishop);
            ++s.ownerMoves;
            if (b.squares[m.to]) {
                check(kind(b.squares[m.to])==Knight);
                ++s.captures;
            }
            check(shuttle::denied(Board(play(b,m)),owner));
        }
        return;
    }
    int j=0;
    for(int i=0;i<options.count;i++)check(!b.squares[options.items[i].to]);
    while(j<options.count && kind(b.squares[options.items[j].from])!=Bishop)++j;
    check(j<options.count);
    auto m=options.items[j];
    Position next=play(b,m);
    auto replies=legal(next);
    check(replies.count>0);
    for(int i=0;i<replies.count;i++) {
        auto last=play(next,replies.items[i]);
        check(!last.squares[m.from] && last.squares[m.to]==b.squares[m.from]);
        auto back=legal(last);
        bool found=false;
        for(int k=0;k<back.count;k++) {
            auto r=back.items[k];
            if(r.from==m.to && r.to==m.from)found=true;
        }
        check(found);
        check(shuttle::denied(Board(play(last,Move{m.to,m.from,0})),owner));
        ++s.returns;
    }
}
void put(Stats& s, Position b,int owner) {
    for(int t=0;t<2;t++){ b.side=t;inspect(s,b,owner); }
}
}
void fixtures() {
    // The frozen white pawn stops the a1 bishop. White wins by
    // stalemate regardless of the bishop on h7. Do not cut this.
    auto stuck = parse("8/7b/8/8/8/1p6/1P6/B7 w - -");
    check(!legal(stuck).count && !shuttle::denied(Board(stuck),0));
    // The opposing bishop itself must be able to shuttle too.
    auto trapped = parse("8/7B/8/8/8/8/1p6/b7 w - -");
    check(!shuttle::denied(Board(trapped),0));
    auto same = parse("7b/8/8/8/8/8/8/B7 w - -");
    check(!shuttle::denied(Board(same),0));
    auto taken = parse("8/8/8/8/8/8/8/B7 w - -");
    check(!shuttle::denied(Board(taken),0));
    auto mobilePawn = parse("8/7b/8/8/8/8/1P6/B7 w - -");
    check(!shuttle::denied(Board(mobilePawn),0));
    auto capture = parse("8/7b/8/8/8/2n5/8/B7 w - -");
    auto only=legal(capture);
    check(only.count==1 && shuttle::denied(Board(capture),0));
    check(shuttle::denied(Board(play(capture,only.items[0])),0));
    auto knight = parse("8/7b/8/8/8/1n6/8/B7 w - -");
    check(!shuttle::denied(Board(knight),0));
    auto ep = parse("8/7b/8/1p6/8/8/8/B7 w - b6");
    check(!shuttle::denied(Board(ep),0));
    ep.ep=-1; check(shuttle::denied(Board(ep),0));
    auto blocked = parse("8/7b/8/8/8/1pn5/1P6/2B5 w - -");
    check(!shuttle::denied(Board(blocked),0)); // pawn can take the knight
    auto example = parse("8/8/6B1/8/8/2b2P1P/8/5BN1 w - -");
    check(shuttle::denied(Board(example),1));
    check(!shuttle::denied(Board(example),0));
    auto prior = parse("8/8/6B1/4b3/8/5P1P/8/5BN1 b - -");
    check(shuttle::denied(Board(prior),1));
#ifdef CHECK_WDL
    for(auto p:{example,prior}) {
        int value=wdl_filter::query(Board(p));
        check(value != (p.side ? 1 : -1));
        std::cerr << "example turn " << int(p.side) << " WDL " << value << char(10);
    }
#endif
}
int main() try {
#ifdef CHECK_WDL
    if(!load_tables())throw std::runtime_error("no WDL tables");
#endif
    fixtures();
    Stats bare,knight,pawn,lock,doubleB,samples;
    for(int owner=0;owner<2;owner++) {
        const int us=owner<<3, them=us^8;
        for(int i=0;i<64;i++)for(int j=0;j<64;j++) {
            if (i==j)continue;
            Position b{};
            b.squares[i]=Bishop|us;b.squares[j]=Bishop|them;
            put(bare,b,owner);
            for(int k=0;k<64;k++) {
                if(k==i || k==j)continue;
                b.squares[k]=Knight|them;put(knight,b,owner);
                if(k>i){b.squares[k]=Bishop|us;put(doubleB,b,owner);}
                if(k>=8 && k<56) {
                    b.squares[k]=Pawn|them; put(pawn,b,owner);
                    int paired=k+(owner?8:-8);
                    if (paired>=8 && paired<56 && paired!=i && paired!=j) {
                        b.squares[paired]=Pawn|us;put(lock,b,owner);
                        if ((i+j+k)%37==0) for(int r=0;r<64;r++) {
                            if(b.squares[r])continue;
                            b.squares[r]=Knight|them; put(samples,b,owner); b.squares[r]=0;
                        }
                        b.squares[paired]=0;
                    }
                }
                b.squares[k]=0;
            }
        }
    }
    check(bare.accepted==8192 && knight.accepted==253952);
    std::cout<<"army\tinputs\taccepted\towner_moves\tknight_captures\treturns\tknown_wdl\tother_wins\n";
    bare.print("BvB");knight.print("BvBN");pawn.print("BvBP");lock.print("BPvBP");
    doubleB.print("BBvB");samples.print("BPvBNP-sample");
#ifdef CHECK_WDL
    check(knight.labels==knight.accepted);
#endif
    return 0;
} catch (const std::exception& e) {
    std::cerr << e.what() << '\n';return 1;
}
