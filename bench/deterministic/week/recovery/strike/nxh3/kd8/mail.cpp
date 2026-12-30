// Breadth-first non-loss policy, mailbox implementation.
// A legal move index selects a single response. The opponent has all moves.
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#include <queue>
using namespace anti;
using namespace std;
namespace {
// Use only automorphisms of the legal move graph. Do not identify any
// en passant board, and preserve forward pawn direction under reflection.
string orbit(const Position& p){
    static_assert(sizeof(Position)==66);
    int squares[4],n=0;
    bool pawn=false;
    for(int i=0;i<64;++i)if(p.squares[i]){
        if(n==4||p.ep>=0)return string(reinterpret_cast<const char*>(&p),sizeof p);
        squares[n++]=i;
        if(kind(p.squares[i])==Pawn)pawn=true;
    }
    uint64_t result=~uint64_t(0);
    for(int transform=0;transform<(pawn?2:8);++transform){
        unsigned code[4];
        for(int i=0;i<n;++i){
            int q=squares[i],r=q/8,f=q%8;
            switch(transform){
                case 1:f=7-f;break;
                case 2:r=7-r;break;
                case 3:r=7-r;f=7-f;break;
                case 4:swap(r,f);break;
                case 5:swap(r,f);r=7-r;break;
                case 6:swap(r,f);f=7-f;break;
                case 7:swap(r,f);r=7-r;f=7-f;break;
                default:break;
            }
            code[i]=16*(8*r+f)+p.squares[q];
        }
        sort(code,code+n);
        uint64_t x=2+p.side;
        for(int i=0;i<n;++i)x=(x<<10)+code[i];
        result=min(result,x);
    }
    return string(reinterpret_cast<const char*>(&result),sizeof result);
}
void expect(bool p){ if(!p)throw runtime_error("invalid safety policy"); }
}
int main(int argc,char** argv)try{
    ios::sync_with_stdio(false);cin.tie(nullptr);
    expect(argc==2 || (argc==3 && string_view(argv[2])=="black"));
    const bool owner=argc==3;
    Replay r{{},{}};
    auto start=follow(argv[1],r);
    queue<Position> todo;
    unordered_set<string> seen;
    size_t choices=0,ends=0,replies=0;
    auto visit=[&](Position pos){
        auto id=orbit(pos);
        if(seen.insert(id).second)todo.push(pos);
    };
    visit(start.board);
    while(!todo.empty()){
        Position pos=todo.front();todo.pop();
        bool white=false,black=false;
        for(auto pc:pos.squares)
            if(pc)(color(pc)?black:white)=true;
        expect(owner ? white : black);
        auto moves=legal(pos);
        if(!(owner ? black : white)||!moves.count){
            expect(!(owner ? black : white)||bool(pos.side)==owner);
            ++ends;continue;
        }
        sort(moves.items,moves.items+moves.count,[](Move a,Move b){
            return Replay::uci(a)<Replay::uci(b);
        });
        if(bool(pos.side)!=owner){
            replies+=moves.count;
            for(int i=0;i<moves.count;++i)visit(play(pos,moves.items[i]));
        }else{
            int choice=cin.get();
            expect(choice>=0&&choice<moves.count);
            visit(play(pos,moves.items[choice]));
            ++choices;
        }
    }
    expect(cin.peek()==EOF&&!cin.bad());
    cout<<"states "<<seen.size()<<" choices "<<choices<<(owner?" white_moves ":" black_moves ")<<replies<<" terminals "<<ends<<'\n';
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
