// Independent CPU replay of compact strategy streams. Discover the graph
// from legal moves in stream order. Check clocks in reverse DFS finish order.
#define ANTICHESS_BITS_LIBRARY
#include "../../shortcut/bits.cpp"
#include <bit>
#include <filesystem>
#include <fstream>
#include <memory>
#include <sstream>
#include <unordered_set>

namespace {
using Count = __uint128_t;
using Id = uint32_t;
constexpr Id Quiet = Id(1) << 31;
constexpr Id Limit = Quiet - 1;
#ifdef FORWARD_WHITE
constexpr int Winner = 0;
#else
constexpr int Winner = 1;
#endif

string decimal(Count x) {
    string s;
    do { s.push_back(char('0' + x%10)); x/=10; } while(x);
    reverse(s.begin(),s.end());
    return s;
}

// Three bit planes encode each square as Empty..King. Color is the fourth.
// Keep the actual EP marker for stream identity, even if no capture exists.
struct Key {
    uint64_t lo, mid, hi, black;
    uint16_t flags;
    bool operator==(const Key&) const = default;
    Key placement() const { auto v=*this; v.flags&=1; return v; }
};
Key encode(const Board& b) {
    static_assert(Pawn==1 && Knight==2 && Bishop==3 && Rook==4 && Queen==5 && King==6);
    const auto &p=b.pieces;
    Key k{p[Pawn]|p[Bishop]|p[Queen], p[Knight]|p[Bishop]|p[King],
          p[Rook]|p[Queen]|p[King], b.side[1], uint16_t(2*(b.ep+1)+b.turn)};
    require((k.lo|k.mid|k.hi)==(b.side[0]|b.side[1]) && !(b.side[0]&b.side[1]));
    return k;
}
struct Hash {
    size_t operator()(const Key& k) const {
        auto v=k.lo*0x9e3779b97f4a7c15ULL ^ rotl(k.mid,13) ^ rotl(k.hi,27)
             ^ rotl(k.black,44) ^ k.flags;
        v=(v^(v>>30))*0xbf58476d1ce4e5b9ULL;
        v=(v^(v>>27))*0x94d049bb133111ebULL;
        return v^(v>>31);
    }
};
struct Node {
    Count size;  // zero until completely visited, including terminals
    Key key;
    uint32_t first;
    uint16_t degree;
    uint8_t clock;
};
struct Graph {
    // Stable addresses across recursive calls. IDs start at 1. The high
    // bit of an edge distinguishes a reversible move from a clock reset.
    static constexpr unsigned shift=13, block=1u<<shift;
    vector<unique_ptr<Node[]>> chunks;
    vector<uint64_t> slots = vector<uint64_t>(1024);
    vector<Id> edges, finished, specials;
    Id length=0;
    Node &at(Id id) { return chunks[(id-1)>>shift][(id-1)&(block-1)]; }
    size_t locate(const Key& key, uint64_t hash) {
        size_t mask=slots.size()-1;
        size_t i=hash&mask;
        while (auto s=slots[i]) {
            if ((s>>32)==(hash>>32) && at(Id(s)).key==key) break;
            i=(i+1)&mask;
        }
        return i;
    }
    void grow() {
        slots.assign(slots.size()*2,0);
        for(Id id=1;id<=length;++id) {
            const auto& k=at(id).key;
            auto h=Hash{}(k);
            slots[locate(k,h)]=(h&0xffffffff00000000ULL)|id;
        }
    }
    pair<Id,bool> intern(const Key& key) {
        if (size_t(length)*10 >= slots.size()*7) grow();
        auto hash=Hash{}(key);
        auto slot=locate(key,hash);
        if (auto id=Id(slots[slot])) return {id,false};
        require(length<Limit);
        if (!(length&(block-1))) chunks.emplace_back(make_unique_for_overwrite<Node[]>(block));
        auto id=++length;
        at(id)={0,key,0,0,0};
        slots[slot]=(hash&0xffffffff00000000ULL)|id;
        return {id,true};
    }
    // Each edge transfers the highest reachable quiet clock once. Longest
    // full-history depth uses the same order but does not reset on capture.
    unsigned validate(unsigned prefix, unsigned clock) {
        require(!finished.empty() && finished.back()==1 && prefix<=512 && clock<=99);
        vector<uint16_t> depth(size_t(length)+1);
        at(1).clock=uint8_t(clock);
        unsigned height=0;
        for(auto it=finished.rbegin();it!=finished.rend();++it) {
            Id id=*it;
            const auto& v=at(id);
            height=max(height,unsigned(depth[id]));
            require(prefix+height<=512 && (v.degree==0 || v.clock<99));
            for(unsigned i=0;i<v.degree;++i) {
                Id edge=edges[v.first+i], to=edge&Limit;
                depth[to]=max(depth[to],uint16_t(depth[id]+1));
                if(edge&Quiet) {
                    auto &w=at(to);
                    w.clock=max(w.clock,uint8_t(v.clock+1));
                }
            }
        }
        // Returning to a placement after losing its EP right can repeat
        // a position without an exact-key cycle. Only quiet paths can do so.
        for(Id start:specials) {
            auto k=at(start).key.placement();
            Id end=Id(slots[locate(k,Hash{}(k))]);
            if(!end) continue;
            vector<Id> todo{start};
            unordered_set<Id> seen;
            while(!todo.empty()) {
                Id id=todo.back();todo.pop_back();
                require(id!=end);
                if(!seen.insert(id).second)continue;
                const auto &v=at(id);
                for(unsigned i=0;i<v.degree;++i) {
                    Id edge=edges[v.first+i];
                    if(edge&Quiet)todo.push_back(edge&Limit);
                }
            }
        }
        return height;
    }
};
struct Verifier {
    Graph graph;
    unordered_set<Key,Hash> prefix;
    istream &stream;
    size_t choices=0;
    explicit Verifier(istream& input):stream(input) {}
    Id walk(const State& s,unsigned depth) {
        require(depth<=512);
        auto key=encode(s.board);
        auto [id,fresh]=graph.intern(key);
        Node& node=graph.at(id);
        if(!fresh) {
            require(node.size!=0); // a back-edge to an active node is a cycle
            return id;
        }
        require(!prefix.contains(key.placement()));
        if(s.board.ep>=0) graph.specials.push_back(id);
        MoveBuffer<MaxMoves> all;
        expand(s.board,tables,all);
        require(all.count<=MaxMoves);
        int count=max(0,all.count);
        const bool opponent=s.board.side[s.board.turn^1]!=0;
        if(!opponent || !count) {
            require(opponent==(s.board.turn==Winner));
            count=0;
        } else if(s.board.turn==Winner) {
            string move;
            require(bool(getline(stream,move)));
            int found=0;
            for(int j=0;j<count;++j) {
                if(uci(all.moves[j])==move) {
                    all.moves[0]=all.moves[j];
                    ++found;
                }
            }
            require(found==1);
            ++choices;
            count=1;
        } else {
            sort(all.moves,all.moves+count,[](Move a,Move b){return uci(a)<uci(b);});
        }
        require(graph.edges.size()+count<=UINT32_MAX);
        node.first=uint32_t(graph.edges.size());
        node.degree=uint16_t(count);
        graph.edges.resize(graph.edges.size()+count);
        Count size=1;
        for(int i=0;i<count;++i) {
            auto next=s.after(all.moves[i]);
            Id child=walk(next,depth+1);
            graph.edges[node.first+i]=child|(next.quiet ? Quiet : 0);
            Count part=graph.at(child).size;
            require(part<=~Count(0)-size);
            size+=part;
        }
        node.size=size;
        graph.finished.push_back(id);
        return id;
    }
};
}
#ifndef FORWARD_LIBRARY
int main(int argc,char** argv) try {
    require(argc==2);
    set<string> seen;
    string line;
    size_t row=0;
    while(getline(cin,line)) {
        istringstream fields(line);
        string key;
        unsigned present;
        require(bool(fields>>key>>present) && seen.insert(key).second && present<=1);
        auto path=filesystem::path(argv[1])/(to_string(++row)+".dag");
        Audit a{{},{}};
        auto state=a.start(key);
        if(!present) {require(!filesystem::exists(path));continue;}
        ifstream input(path);
        require(bool(input));
        Verifier v(input);
        for(const auto& board:a.path)v.prefix.insert(encode(board).placement());
        auto root=v.walk(state,a.path.size());
        auto height=v.graph.validate(a.path.size(),state.quiet);
        require(input.peek()==EOF && !input.bad());
        cout<<key<<'\t'<<(state.board.turn==Winner?1:-1)<<'\t'
            <<decimal(v.graph.at(root).size)<<'\t'<<v.graph.length<<'\t'
            <<v.choices<<'\t'<<height<<'\n';
    }
    require(cin.eof() && row && !cin.bad() && cout.flush());
} catch(const exception& e) {
    cerr<<e.what()<<'\n';
    return 1;
}
#endif
