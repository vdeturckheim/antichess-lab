// Breadth-first White non-loss policy, mailbox implementation.
// A legal move index selects a single White response. Black has all moves.
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#include <queue>
using namespace anti;
using namespace std;
namespace {
void expect(bool p){ if(!p)throw runtime_error("invalid safety policy"); }
}
int main(int argc,char** argv)try{
    expect(argc==2);
    Replay r{{},{}};
    auto start=follow(argv[1],r);
    queue<Position> todo;
    unordered_set<string> seen;
    size_t choices=0,ends=0,replies=0;
    auto visit=[&](Position pos){
        static_assert(sizeof(Position)==66);
        string id(reinterpret_cast<const char*>(&pos),sizeof pos);
        if(seen.insert(id).second)todo.push(pos);
    };
    visit(start.board);
    while(!todo.empty()){
        Position pos=todo.front();todo.pop();
        bool white=false,black=false;
        for(auto pc:pos.squares)
            if(pc)(color(pc)?black:white)=true;
        expect(black);
        auto moves=legal(pos);
        if(!white||!moves.count){
            expect(!white||!pos.side);
            ++ends;continue;
        }
        sort(moves.items,moves.items+moves.count,[](Move a,Move b){
            return Replay::uci(a)<Replay::uci(b);
        });
        if(pos.side){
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
    cout<<"states "<<seen.size()<<" choices "<<choices<<" black_moves "<<replies<<" terminals "<<ends<<'\n';
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
