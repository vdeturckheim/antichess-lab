#define FORWARD_LIBRARY
#include "verify.cpp"
#include <random>
namespace {
template<class F> void reject(F f) {
    bool threw=false;
    try {f();} catch(const runtime_error&) {threw=true;}
    require(threw);
}
Key slot(unsigned i) {return Key{i,0,0,0,0};}
void add(Graph& graph,unsigned n) {
    while(graph.length<n) {
        auto [i,fresh]=graph.intern(slot(graph.length+1));
        require(fresh && i==graph.length);
    }
}
void link(Graph& graph,Id id,initializer_list<Id> children) {
    auto& v=graph.at(id);
    v.first=graph.edges.size();v.degree=children.size();
    graph.edges.insert(graph.edges.end(),children);
}
void diamond(unsigned seed,unsigned prefix,bool reset) {
    Graph g;add(g,4);
    link(g,1,{2,3|Quiet});
    link(g,3,{reset?2u:(2u|Quiet)});
    link(g,2,{4});
    g.finished={4,2,3,1};
    require(g.validate(prefix,seed)==3);
}
void epCase(bool reset) {
    Graph g;
    auto ep=slot(1);ep.flags=36;
    g.intern(ep);g.intern(slot(2));g.intern(ep.placement());
    g.specials={1};g.finished={3,2,1};
    link(g,1,{2|Quiet});link(g,2,{reset?3u:(3u|Quiet)});
    require(g.validate(0,0)==2);
}
// An independent exhaustive enumeration is tractable on small test DAGs.
void enumerate(const Graph& g,Id id,unsigned d,unsigned clock,unsigned& height,bool& ok) {
    auto &v=g.chunks[(id-1)>>Graph::shift][(id-1)&(Graph::block-1)];
    if(v.degree && clock>=99)ok=false;
    height=max(height,d);
    for(unsigned k=0;k<v.degree;++k) {
        Id e=g.edges[v.first+k];
        enumerate(g,e&Limit,d+1,(e&Quiet)?clock+1:0,height,ok);
    }
}
void generated() {
    mt19937 rng(1532);
    for(unsigned t=0;t<1000;++t) {
        Graph g; unsigned n=5+rng()%11;
        add(g,n);
        for(Id id=n;id;--id) {
            g.finished.push_back(id);
            if(id<n) {
                unsigned q=rng()%2?Quiet:0;
                if(id+1<n && rng()%2) {
                    Id j=id+2+rng()%(n-id-1);
                    link(g,id,{(id+1)|q,j|(rng()%2?Quiet:0)});
                } else link(g,id,{(id+1)|q});
            }
        }
        unsigned prefix=492+rng()%21, seed=89+rng()%11, height=0;
        bool legal=true;
        enumerate(g,1,0,seed,height,legal);
        if(legal && prefix+height<=512)require(g.validate(prefix,seed)==height);
        else reject([&]{g.validate(prefix,seed);});
    }
}
}
int main() {
    diamond(96,509,false);
    reject([]{diamond(97,509,false);}); // worse second route reaches 99
    diamond(97,509,true);
    reject([]{diamond(96,510,false);});
    epCase(true);
    reject([]{epCase(false);});
    // Reaching a terminal with the last allowed quiet move is valid.
    Graph g;add(g,2);link(g,1,{2|Quiet});g.finished={2,1};
    require(g.validate(511,98)==1);
    Graph table;add(table,20000);
    for(Id i=1;i<=table.length;++i) {
        auto [id,fresh]=table.intern(slot(i));require(!fresh && id==i);
    }
    // Even an identical artificial hash may not make unlike keys equal.
    require(!table.slots[table.locate(slot(50001),Hash{}(slot(4)))]);
    istringstream stream("");
    Audit a{{},{}};
    auto s=a.start("xc2c4");
    Verifier cycle(stream);
    cycle.graph.intern(encode(s.board));
    reject([&]{cycle.walk(s,1);});
    Verifier repeated(stream);
    repeated.prefix.insert(encode(s.board).placement());
    reject([&]{repeated.walk(s,1);});
    generated();
    require(decimal(1)=="1");
    cout<<"boundary tests and 1000 exhaustive comparisons passed\n";
}
