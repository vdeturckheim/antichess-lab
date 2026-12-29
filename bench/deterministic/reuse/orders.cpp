#include <algorithm>
// Enumerate every legal move order through ply six. Print layout matches only.
#define main expand_cli
#include "bench/frontier/expand.cpp"
#undef main
#include <array>
#include <unordered_map>
using namespace std;
using namespace anti;
using Layout=array<uint8_t,64>;
struct Hash{
    size_t operator()(const Layout& a)const{
        return hash<string_view>{}({reinterpret_cast<const char*>(a.data()),64});
    }
};
Layout layout(const Position& p){
    Layout result;copy_n(p.squares,64,result.begin());return result;
}
int ep(const Position& p){
    if(p.ep<0)return -1;
    auto moves=legal(p);
    for(int j=0;j<moves.count;++j)
        if(moves.items[j].to==p.ep && kind(p.squares[moves.items[j].from])==Pawn)return p.ep;
    return -1;
}
struct Target {string key;int rights,active,clock;};
unordered_map<Layout,vector<Target>,Hash> indexByBoard;
Move path[6];
size_t leaves=0;
void walk(const Position& p,int clock,int depth){
    if(depth==6){
        ++leaves;
        auto it=indexByBoard.find(layout(p));
        if(it==indexByBoard.end())return;
        string key="x";
        for(auto m:path){
            if(m.promotion)throw runtime_error("unexpected early promotion");
            key+=square(m.from)+square(m.to);
        }
        for(const auto& t:it->second)
            cout<<t.key<<'\t'<<key<<'\t'<<(clock==t.clock && p.ep==t.rights)
                <<'\t'<<(clock==t.clock && ep(p)==t.active)<<'\t'<<(ep(p)==t.active)<<'\n';
        return;
    }
    auto moves=legal(p);
    for(int j=0;j<moves.count;++j){
        auto m=path[depth]=moves.items[j];
        bool zero=p.squares[m.to]||kind(p.squares[m.from])==Pawn;
        walk(play(p,m),zero?0:clock+1,depth+1);
    }
}
int main(){
    string key,position;
    while(getline(cin,key,'\t')&&getline(cin,position)){
        auto p=parse(position);
        string part;
        int clock,move;
        istringstream f(position);
        if(!(f>>part>>part>>part>>part>>clock>>move)||move!=4||p.side!=0||key.size()!=25)return 2;
        indexByBoard[layout(p)].push_back({key,p.ep,ep(p),clock});
    }
    walk(parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1"),0,0);
    cerr<<"six-ply sequences="<<leaves<<" layouts="<<indexByBoard.size()<<'\n';
}
