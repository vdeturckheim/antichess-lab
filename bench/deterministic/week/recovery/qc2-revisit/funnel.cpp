// Restrict White offers, regenerate every compulsory Black reply.
// Prints proposals for the DAG assembler. Never a standalone verdict.
#define ANTICHESS_COMBINE_LIBRARY
#include "bench/deterministic/combine/combine.cpp"
using namespace std;
using namespace anti;
struct Entry {bool ok=false; string move;};
map<string, Entry> memo;
string id(const Position& b){
    return string(reinterpret_cast<const char*>(&b),sizeof b);
}
string goal;
bool solve(const Position& b,int depth=0){
    if(id(b)==goal)return true;
    auto [it,fresh]=memo.try_emplace(id(b));
    if(!fresh)return it->second.ok;
    if(depth>22)return false;
    auto moves=legal(b);
    if(!moves.count)return false;
    if(b.side){
        for(int i=0;i<moves.count;i++){
            auto m=moves.items[i];
            if(m.promotion || !solve(play(b,m),depth+1))return false;
        }
        return it->second.ok=true;
    }
    const vector<string> choices={
        "h1d1","d1d3","h5e2","c1f4","c1d2","d2f4","d2e3","f4e3",
        "c1e3","e3f4","f4d2","h1e1","e1d1","d1e1","c1g5","g5f4",
        "c1h6","h6f4","e3d2","d2c1","e3c1","f4c1","h1f1","f1d1",
        "d1f1","d1d4","d4d3","d1d2","d2d3","d3d4","d3d2","d3d1",
        "h5g4","g4e2","g4f3","f3e2","h5f3","f3h5","f3g4","g4h5",
        "b8b7","b7b8","b8b6","b6b8","b8b5","b5b8","b8b4","b4b8",
        "b8b1","b1b8","b8b2","b2b8","b8b3","b3b8","a1b1","b1a1"};
    for(auto &s:choices)for(int i=0;i<moves.count;i++){
        auto m=moves.items[i];
        if(Replay::uci(m)!=s)continue;
        if(solve(play(b,m),depth+1)){
            it->second.move=s;
            return it->second.ok=true;
        }
    }
    return false;
}
void emit(const Position& b,const string& k){
    if(id(b)==goal){cout<<k<<'\n';return;}
    auto moves=legal(b);
    for(int i=0;i<moves.count;i++){
        auto m=moves.items[i];auto s=Replay::uci(m);
        if(!b.side&&memo.at(id(b)).move!=s)continue;
        emit(play(b,m),k+s);
    }
}
int main(){
    string k;
    if(!(cin>>k))return 1;
    Replay r{{},{}};
    goal=id(follow(k,r).board);
    while(cin>>k){
        Replay p{{},{}};
        auto b=follow(k,p).board;
        if(solve(b))emit(b,k);
        else cerr<<k<<'\n';
    }
}
