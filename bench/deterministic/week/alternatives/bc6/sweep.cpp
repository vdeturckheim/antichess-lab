// Ask whether White can force a win with at most q noncaptures by Black
// on every path. White is unrestricted. Each Black move removes one
// White piece or spends a unit of q, so even the relaxed game is finite.
// Exact, collision-checked memoization is at White turns only.
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#include <array>
#include <climits>
#include <unordered_map>
using namespace std;
using namespace anti;

namespace {
using Cost = unsigned long long;
constexpr Cost inf = ULLONG_MAX;
struct Plan {
    Cost cost = inf;
    Move choice{};
};
using Key = array<unsigned char,34>;
struct Hash {
    size_t operator()(const Key& k) const {
        return hash<string_view>{}({reinterpret_cast<const char*>(k.data()), k.size()});
    }
};
Key identity(const Position& p, unsigned q) {
    Key key{};
    for (unsigned i=0; i<32; ++i)
        key[i]=p.squares[i*2] | (p.squares[i*2+1]<<4);
    key[32]=p.ep+1;
    key[33]=q;
    return key;
}
bool hasOpponent(const Position& p) {
    for (auto pc:p.squares) if (pc && color(pc)!=p.side) return true;
    return false;
}
bool quiet(const Position& p, Move m) {
    return !p.squares[m.to] && !(kind(p.squares[m.from])==Pawn && m.to==p.ep);
}
struct Sweep {
    unordered_map<Key,Plan,Hash> memo;
    size_t limit;
    Cost solve(const Position& p, unsigned q) {
        if (p.side) {
            if (!hasOpponent(p)) return 1;
            auto ms=legal(p);
            if (!ms.count || (!q && quiet(p,ms.items[0]))) return inf;
            Cost sum=1;
            for (int i=0; i<ms.count; ++i) {
                Move m=ms.items[i];
                if (!q && quiet(p,m)) throw runtime_error("mixed capture list");
                Cost child=solve(play(p,m), q-quiet(p,m));
                if (child==inf) return inf;
                if (child>=inf-sum) throw overflow_error("proof size");
                sum+=child;
            }
            return sum;
        }
        auto key=identity(p,q);
        if (auto it=memo.find(key); it!=memo.end()) return it->second.cost;
        Plan plan;
        if (hasOpponent(p)) {
            auto ms=legal(p);
            if (!ms.count) plan.cost=1;
            for (int i=0; i<ms.count; ++i) {
                Move m=ms.items[i];
                auto child=solve(play(p,m),q);
                if (child==inf) continue;
                if (child==inf-1) throw overflow_error("proof size");
                plan={child+1,m};
                break;
            }
        }
        if (memo.size()>=limit) throw length_error("state limit");
        memo.emplace(key,plan);
        return plan.cost;
    }
    void emit(const Position& p,unsigned q,ostream& out) const {
        out<<"{\"outcome\":\""<<(p.side?"loss":"win")<<"\",\"children\":[";
        if (hasOpponent(p)) {
            auto ms=legal(p);
            if (!p.side && ms.count) {
                ms.items[0]=memo.at(identity(p,q)).choice;
                ms.count=1;
            }
            for (int i=0; i<ms.count; ++i) {
                Move m=ms.items[i];
                if (i) out<<',';
                out<<"{\"move\":\""<<Replay::uci(m)<<"\",\"proof\":";
                emit(play(p,m),q-(p.side && quiet(p,m)),out);
                out<<'}';
            }
        }
        out<<"]}";
    }
};
}
int main(int argc,char** argv) try {
    if (argc!=3) throw runtime_error("sweep MAX_BLACK_NONCAPTURES STATE_LIMIT < keys");
    auto q=stoull(argv[1]);
    if (q>32) throw runtime_error("budget too high");
    Sweep s{{},stoull(argv[2])};
    string key;
    while (cin>>key) {
        Replay path{{},{}};
        auto pos=follow(key,path);
        size_t before=s.memo.size();
        auto n=s.solve(pos.board,q);
        if (n!=inf) {
            ostringstream json;
            s.emit(pos.board,q,json);
            path.json=json.view();
            if (path.check(pos.board,pos.clock)!=!pos.board.side || !path.json.empty() || path.nodes!=n)
                throw runtime_error("replay mismatch");
            cout<<key<<'\t'<<json.view()<<'\n';
        }
        cerr<<key<<'\t'<<q<<'\t'<<s.memo.size()-before<<'\t'<<(n==inf?0:n)<<'\n';
    }
    if (!cin.eof() || !cout.flush() || !cerr.flush()) throw runtime_error("stream");
} catch(const exception& e) { cerr<<e.what()<<'\n';return 1; }
