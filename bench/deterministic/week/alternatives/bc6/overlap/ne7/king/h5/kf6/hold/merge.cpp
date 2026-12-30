// Propose a White strategy by reading complete move streams and connecting
// their approach moves. This utility awards no wins. Always run both checkers.
#define ANTICHESS_BITS_LIBRARY
#include "shortcut/bits.cpp"
#include "stable.hpp"
#include <unordered_map>
#include <fstream>
#include <filesystem>
using namespace anti;
using namespace std;
namespace {
using Key=__uint128_t;
struct Hash {
    size_t operator()(Key k)const{
        return uint64_t(k) ^ (uint64_t(k>>64)*0x9e3779b97f4a7c15ULL);
    }
};
Key id(const Board& b) {
#include "large.inc"
    Key v=256+((b.ep+1)<<1)+b.turn;
    for(int p=1;p<=6;++p) for(Bits x=b.pieces[p];x;x&=x-1){
        int i=low(x);
        v=(v<<10)|(p<<7)|((b.side[1]&bit(i))?64:0)|i;
    }
    return v;
}
unsigned rankMove(Move m){
    auto sq=[](unsigned n){return n%8*8+n/8;};
    return (sq(m.from)*64+sq(m.to))*128+" pnbrqk"[m.promotion];
}
struct Action {
    unsigned run=0;
    Move move{};
    bool active=false,stored=false,hint=false;
};
struct Merge {
    StableTable<Key,Action,Hash> entries;
    size_t seen=0, decisions=0, conflicts=0;
    unsigned run=0;
    ifstream in;
    ofstream out;
    // Add White edges that connect the requested history to a source.
    // Complete source choices take precedence over connection hints.
    void connect(State s,string_view route) {
        while(!route.empty()){
            auto moves=s.moves();
            auto it=find_if(moves.begin(),moves.end(),
                            [&](Move m){return route.starts_with(uci(m));});
            require(it!=moves.end());
            if(!s.board.turn){
                auto& a=entries[id(s.board)];
                if(!a.stored){
                    require(!a.hint || uci(a.move)==uci(*it));
                    a.hint=true;
                    a.move=*it;
                }
            }
            route.remove_prefix(uci(*it).size());
            s=s.after(*it);
        }
    }
    void walk(const Board& b,bool write,unsigned depth=0) {
        require(depth<=512);
        auto& a=entries[id(b)];
        if(a.run==run){require(!a.active);return;}
        ++seen;
        a.run=run;
        a.active=true;
        MoveBuffer<MaxMoves> options;
        expand(b,tables,options);
        require(options.count<=MaxMoves);
        if(options.count<=0) require((options.count==0)==(!b.turn));
        else if(!b.turn) {
            ++decisions;
            Move m;
            if(write) {
                if(!(a.hint || a.stored))throw runtime_error("incomplete strategy");
                m=a.move;
                require(any_of(options.moves,options.moves+options.count,
                               [&](Move x){return rankMove(m)==rankMove(x);}));
                out<<uci(m)<<'\n';
            } else {
                string choice;
                require(bool(getline(in,choice)) && !in.eof());
                auto end=options.moves+options.count;
                auto it=find_if(options.moves,end,[&](Move x){return uci(x)==choice;});
                require(it!=end);
                m=*it;
                // Traverse each original source with its own choices, even
                // when a previous source has already prescribed a move.
                if(a.stored) conflicts+=rankMove(m)!=rankMove(a.move);
                else {a.move=m;a.stored=true;}
            }
            walk(b.after(m),write,depth+1);
        } else {
            sort(options.moves,options.moves+options.count,
                 [](Move a,Move b){return rankMove(a)<rankMove(b);});
            for(int i=0;i<options.count;++i)walk(b.after(options.moves[i]),write,depth+1);
        }
        a.active=false;
    }
};
}
int main(int argc,char** argv)try{
    if(argc!=3)throw runtime_error("merge ROOT NEW_DIR < history-tab-stream");
    ios::sync_with_stdio(false);
    const string root(argv[1]);
    const auto start=Audit{{},{}}.start(root);
    const filesystem::path dst(argv[2]);
    require(filesystem::create_directory(dst));
    Merge s;
    string line;
    while(getline(cin,line)){
        auto tab=line.find('\t');
        require(tab!=string::npos);
        string path=line.substr(0,tab);
        require(path.starts_with(root));
        auto pos=Audit{{},{}}.start(path);
        s.connect(start,string_view(path).substr(root.size()));
        s.in.open(line.substr(tab+1));
        require(bool(s.in) && ++s.run);
        s.walk(pos.board,false);
        require(s.in.peek()==EOF && !s.in.bad());
        s.in.close();
    }
    require(cin.eof() && !cin.bad() && s.run && ++s.run);
    cerr<<"sources "<<s.run-1<<" states "<<s.entries.size()
        <<" conflicting choices "<<s.conflicts<<'\n';
    s.seen=s.decisions=0;
    s.out.open(dst/"partial");
    require(bool(s.out));
    s.walk(start.board,true);
    s.out.close();
    require(bool(s.out));
    filesystem::rename(dst/"partial",dst/"1.dag");
    cout<<s.seen<<'\t'<<s.decisions<<'\n';
    return !cout.flush();
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
