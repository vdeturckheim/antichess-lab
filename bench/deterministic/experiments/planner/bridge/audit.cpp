// Second verifier for depth-first strategy streams. Bitboard move
// generation is independent of the square-array DAG replayer.
#include "src/board.hpp"
#include "src/fen.hpp"
#include <algorithm>
#include <vector>
#include <fstream>
#include <iostream>
#include <limits>
#include <unordered_set>
#include <unordered_map>
using namespace anti;
using namespace std;
namespace {
void ensure(bool ok) { if(!ok) throw runtime_error("invalid strategy"); }
string text(Move m) {
    string s{char('a'+m.from%8),char('1'+m.from/8),char('a'+m.to%8),char('1'+m.to/8)};
    if(m.promotion)s+=" pnbrqk"[m.promotion];
    return s;
}
string key(Board b,bool ep=true) {
    if(!ep)b.ep=-1;
    return string(reinterpret_cast<const char*>(&b),sizeof(b));
}
bool reset(const Board& b,Move m) {
    return (b.pieces[Pawn]&bit(m.from)) || (b.side[b.turn^1]&bit(m.to));
}
vector<Move> choices(const Board& b) {
    MoveBuffer<MaxMoves> list;
    expand(b,tables,list);
    ensure(list.count<=MaxMoves);
    return vector<Move>(list.moves,list.moves+max(0,list.count));
}
struct Visit {
    uint64_t total=0;
    unsigned height=0,quiet=0;
    vector<string> reversible;
};
struct Audit {
    ifstream stream;
    unordered_map<string,Visit> done;
    unordered_set<string> earlier;
    vector<Board> enPassant;
    size_t decisions=0;
    unsigned maxQuiet=0;
    Visit& walk(const Board& b,unsigned ply) {
        ensure(ply<=512 && !earlier.contains(key(b,false)));
        auto [it,fresh]=done.try_emplace(key(b));
        Visit& node=it->second;
        if(!fresh) {
            ensure(node.total!=0 && node.height+ply<=512);
            return node;
        }
        if(b.ep>=0)enPassant.push_back(b);
        auto moves=choices(b);
        if(moves.empty()) {
            // Opponent already empty wins. Otherwise mover wins by
            // having no pieces or no moves. Only Black may win.
            ensure(b.side[1-b.turn] ? b.turn==1 : b.turn==0);
            node.total=1;
            return node;
        }
        if(b.turn==1) {
            string s;
            ensure(bool(getline(stream,s)));
            auto chosen=find_if(moves.begin(),moves.end(),[&](Move m){return text(m)==s;});
            ensure(chosen!=moves.end());
            moves.front()=*chosen;
            moves.resize(1);
            ++decisions;
        } else {
            sort(moves.begin(),moves.end(),[](Move a,Move c){return text(a)<text(c);});
        }
        uint64_t count=1;
        node.quiet=1;
        for(auto m:moves) {
            auto child=b.after(m);
            const auto& next=walk(child,ply+1);
            ensure(next.total<=numeric_limits<uint64_t>::max()-count);
            count+=next.total;
            node.height=max(node.height,next.height+1);
            if(!reset(b,m)) {
                node.quiet=max(node.quiet,next.quiet+1);
                node.reversible.push_back(key(child));
            }
        }
        maxQuiet=max(maxQuiet,node.quiet);
        ensure(maxQuiet<=99);
        node.total=count;
        return node;
    }
    // Losing an en passant right can change the lookup key for a
    // repeated placement. Only reversible edges can return to it.
    void checkEp() const {
        for(const auto& b:enPassant) {
            string goal=key(b,false);
            if(!done.contains(goal))continue;
            unordered_set<string> visited;
            vector<string> todo{key(b)};
            while(!todo.empty()) {
                auto id=move(todo.back());todo.pop_back();
                ensure(id!=goal);
                if(!visited.insert(id).second)continue;
                for(const auto& next:done.at(id).reversible)todo.push_back(next);
            }
        }
    }
};
}
int main(int argc,char** argv) try {
    ensure(argc==3);
    Audit a{ifstream(argv[2])};
    ensure(bool(a.stream));
    Board b(parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1"));
    string_view history(argv[1]);
    ensure(history.starts_with("x"));
    history.remove_prefix(1);
    unsigned clock=0,ply=0;
    while(!history.empty()) {
        ensure(a.earlier.insert(key(b,false)).second && clock<99 && ply<512);
        auto moves=choices(b);
        auto it=find_if(moves.begin(),moves.end(),[&](Move m){return history.starts_with(text(m));});
        ensure(it!=moves.end());
        clock=reset(b,*it)?0:clock+1;
        b=b.after(*it);
        history.remove_prefix(text(*it).size());
        ++ply;
    }
    auto& stats=a.walk(b,ply);
    ensure(stats.quiet+clock<=99 && a.stream.peek()==EOF && !a.stream.bad());
    a.checkEp();
    cout<<argv[1]<<'\t'<<(b.turn?1:-1)<<'\t'<<stats.total<<'\t'<<a.done.size()
        <<'\t'<<a.decisions<<'\t'<<stats.height<<'\t'<<a.maxQuiet<<'\n';
    return cout.flush()?0:1;
} catch(const exception& e) {
    cerr<<e.what()<<'\n';
    return 1;
}
