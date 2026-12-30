// Independently replay the same non-loss graph with 64-square rules.
// First-capture exits are conditional on the same external table labels.
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#include <queue>
extern "C" size_t load_tables();
extern "C" int probe(const uint8_t*,int,int);
using namespace anti;
using namespace std;
namespace {
void good(bool ok){if(!ok)throw runtime_error("invalid Black policy");}
}
int main(int argc,char** argv)try{
    good(argc==2&&getenv("WDL")&&load_tables());
    Replay replay{{},{}};
    Position root=follow(argv[1],replay).board;
    queue<Position> todo;
    unordered_set<string> visited;
    auto add=[&](const Position& b){
        static_assert(sizeof(Position)==66);
        good(b.ep==-1);
        string code;
        code.reserve(15);
        code.push_back(char(b.side));
        for(int i=0;i<64;++i)if(b.squares[i]){
            code.push_back(char(i));code.push_back(char(b.squares[i]));
        }
        if(visited.insert(code).second)todo.push(b);
    };
    add(root);
    size_t decisions=0,edges=0,ends=0,win=0,other=0;
    while(!todo.empty()){
        Position b=todo.front();todo.pop();
        bool white=false,black=false;
        for(auto pc:b.squares)if(pc)(color(pc)?black:white)=true;
        good(white);
        int pieces=0;
        for(auto pc:b.squares)pieces+=pc!=0;
        if(pieces==6){
            uint8_t cells[64]{};
            for(int i=0;i<64;++i)cells[i]=b.squares[i];
            int val=probe(cells,b.side,b.ep);
            if(val==2)++other;
            else{good(val==(b.side?1:-1));++win;}
            continue;
        }
        good(pieces==7);
        auto moves=legal(b);
        if(!black||!moves.count){good(b.side);++ends;continue;}
        vector<pair<string,int>> order;
        for(int i=0;i<moves.count;++i)order.emplace_back(Replay::uci(moves.items[i]),i);
        sort(order.begin(),order.end());
        if(!b.side){
            for(auto& [name,index]:order)add(play(b,moves.items[index]));
            edges+=order.size();
        }else{
            int index=cin.get();
            good(index>=0&&index<moves.count);
            add(play(b,moves.items[order[index].second]));
            ++decisions;
        }
    }
    good(cin.peek()==EOF&&!cin.bad());
    cout<<"states "<<visited.size()<<" choices "<<decisions<<" white_moves "<<edges<<" terminals "<<ends<<" other "<<other<<" black "<<win<<'\n';
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
