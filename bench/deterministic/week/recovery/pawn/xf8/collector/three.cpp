// White attractor for a lone black king against up to two white men.
// Searches all descendants of the specified roots. The independent DAG
// replays, including the opening prefix, are the only accepted witnesses.
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#include <algorithm>
#include <queue>
#include <unordered_set>
#include <iostream>
#include <fstream>
using namespace std;
using namespace anti;
using Id=uint32_t;
constexpr Id stride=385;
struct Node {Id head=0; uint16_t outstanding=0,rank=0; };
struct Arc {Id parent,next;};
vector<Node> nodes(64*stride*stride*2);
vector<Arc> edges(1);
vector<Id> todo;
queue<Id> won;
// There are no Black pawns. The EP field never changes the legal moves.
// Export deduplicates exact boards, with the EP square included.
Id indexOf(const Position& b){
    Id k=64,p=0,q=0;
    for(Id i=0;i<64;i++) {
        auto pc=b.squares[i];
        if(!pc) continue;
        if(color(pc)){
            if(kind(pc)!=King||k!=64) throw runtime_error("expected lone Black king");
            k=i;
        }else{
            if(p) throw runtime_error("at most two White pieces");
            p=q;q=(pc-1)*64+i+1;
        }
    }
    return 2*((k*stride+p)*stride+q)+b.side;
}
Position decode(Id i){
    Position b; b.side=i&1;i/=2;
    for(int j=0;j<2;j++){
        auto pc=i%stride;i/=stride;
        if(pc)b.squares[(pc-1)%64]=1+(pc-1)/64;
    }
    b.squares[i]=King|8;
    return b;
}
void discover(Id i){
    if(i>=nodes.size()) return;
    if(!nodes[i].outstanding){
        nodes[i].outstanding=1;
        todo.push_back(i);
    }
}
void solve(){
    edges.reserve(34000000);
    for(size_t n=0;n<todo.size();++n) {
        auto i=todo[n];
        auto b=decode(i); auto ms=legal(b);
        if(((i/2)%(stride*stride))==0||(!b.side&&!ms.count)){
            nodes[i].rank=1;
            won.push(i);
            continue;
        }
        if(!ms.count)continue;
        if(b.side)nodes[i].outstanding=ms.count;
        for(int j=0;j<ms.count;j++){
            auto child=indexOf(play(b,ms.items[j]));
            if(child>=nodes.size())continue;
            discover(child);
            edges.push_back({i,nodes[child].head});
            nodes[child].head=edges.size()-1;
        }
    }
    while(!won.empty()){
        Id i=won.front();won.pop();
        for(auto a=nodes[i].head;a;a=edges[a].next){
            auto j=edges[a].parent;
            auto &parent=nodes[j];
            if(parent.rank||--parent.outstanding) continue;
            parent.rank=1+nodes[i].rank;
            won.push(j);
        }
    }
    cerr<<"expanded "<<todo.size()<<" edges "<<edges.size()-1<<'\n';
}
string uci3(Move m){
    string x{char('a'+m.from%8),char('1'+m.from/8),char('a'+m.to%8),char('1'+m.to/8)};
    if(m.promotion)x+=" pnbrqk"[m.promotion];
    return x;
}
struct Emit {
    ostream &out;
    unordered_set<string> seen;
    void visit(Position b){
        if(!seen.emplace(reinterpret_cast<const char*>(&b),sizeof(b)).second)return;
        auto rank=nodes.at(indexOf(b)).rank;
        if(!rank)throw runtime_error("missing rank");
        if(rank==1)return;
        auto ms=legal(b);
        sort(ms.items,ms.items+ms.count,[](auto a,auto b){return uci3(a)<uci3(b);});
        for(int i=0;i<ms.count;i++){
            auto c=play(b,ms.items[i]);auto id=indexOf(c);
            if(id>=nodes.size()||!nodes[id].rank||nodes[id].rank>=rank) {
                if(b.side)throw runtime_error("invalid black edge");
                continue;
            }
            if(!b.side)out<<uci3(ms.items[i])<<'\n';
            visit(c);
            if(!b.side)return;
        }
        if(!b.side)throw runtime_error("no witness");
    }
};
int main() try {
    string k;vector<pair<string,Position>> rows;
    while(cin>>k){
        Replay h{{},{}};auto b=follow(k,h).board;
        if (indexOf(b) >= nodes.size()) throw runtime_error("missing Black king");
        rows.emplace_back(k,b);discover(indexOf(b));
    }
    if (rows.empty() || !cin.eof()) throw runtime_error("invalid input");
    solve();
    size_t n=0;
    for(auto &[key,b]:rows){
        ++n;
        auto r=nodes.at(indexOf(b)).rank;
        cerr<<n<<" rank "<<r<<'\n';
        cout<<key<<'\t'<<bool(r)<<'\n';
        if(r){
            ofstream f(to_string(n)+".dag");
            Emit{f}.visit(b);
            if(!f.flush()) throw runtime_error("write failed");
        }
    }
}
catch(const exception &e) {
    cerr << e.what() << '\n';
    return 1;
}
