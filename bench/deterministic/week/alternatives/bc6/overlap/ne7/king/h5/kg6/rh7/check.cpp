// Check a complete list of leaf paths using the independent mailbox rules.
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#include <set>
#include <cstring>
using namespace std;
using namespace anti;
extern "C" size_t load_tables();
extern "C" int probe(const uint8_t*,int,int);
namespace {
void insist(bool ok){if(!ok)throw runtime_error("invalid conditional proof");}
set<string> seen;
vector<string> paths;
size_t indexRead=0,visited=0,decisions=0,replies=0,bexit=0,wexit=0,deepest=0;
void replay(const string& path,Position b,size_t depth){
    insist(indexRead<paths.size()&&paths[indexRead].starts_with(path));
    ++visited;
    static_assert(sizeof(Position)==66);
    seen.emplace(reinterpret_cast<const char*>(&b),sizeof(b));
    int count=0;
    for(auto pc:b.squares)if(pc)++count;
    if(count==6){
        insist(paths[indexRead++]==path);
        // Replay this path again from the opening with the draw checks.
        Replay audit{{},{}};
        auto leaf=follow(path,audit);
        insist(!leaf.clock&&!memcmp(&leaf.board,&b,sizeof b));
        uint8_t cells[64]{};
        for(int i=0;i<64;++i)cells[i]=b.squares[i];
        insist(probe(cells,b.side,b.ep)==(b.side?-1:1));
        (b.side?bexit:wexit)++;
        deepest=max(deepest,depth);
        return;
    }
    insist(count>6);
    auto m=legal(b);
    insist(m.count>0);
    sort(m.items,m.items+m.count,[](Move a,Move b){return Replay::uci(a)<Replay::uci(b);});
    if(b.side){
        replies+=m.count;
        for(int j=0;j<m.count;++j)
            replay(path+Replay::uci(m.items[j]),play(b,m.items[j]),depth+1);
    }else{
        ++decisions;
        for(int j=0;j<m.count;++j){
            auto q=path+Replay::uci(m.items[j]);
            if(paths[indexRead].starts_with(q)){
                replay(q,play(b,m.items[j]),depth+1);
                return;
            }
        }
        insist(false);
    }
}
}
int main(int argc,char**argv)try{
    if(argc==3 && string(argv[1])=="--moves"){
        Replay r{{},{}};
        auto m=legal(follow(argv[2],r).board);
        for(int i=0;i<m.count;++i)cout<<argv[2]<<Replay::uci(m.items[i])<<'\n';
        return !cout;
    }
    insist(argc==2&&getenv("WDL")&&load_tables());
    Replay r{{},{}};
    auto b=follow(argv[1],r).board;
    for(string history;cin>>history;)paths.push_back(history);
    insist(cin.eof()&&!cin.bad());
    replay(argv[1],b,0);
    insist(indexRead==paths.size());
    cout<<"paths "<<visited<<" unique "<<seen.size()<<" decisions "<<decisions<<" black_edges "<<replies<<" black_exits "<<bexit<<" white_exits "<<wexit<<" max_plies "<<deepest<<'\n';
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
