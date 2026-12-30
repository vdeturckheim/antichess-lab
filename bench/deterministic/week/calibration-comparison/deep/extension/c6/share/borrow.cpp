// Project a donor strategy onto a related history. All output certificates
// must also pass the independent bitboard replay.
#define ANTICHESS_COMBINE_LIBRARY
#include "combine.cpp"
using namespace std;
namespace {
#include "adapt.hpp"

struct Borrow {
    Store found;
    size_t exact=0, adapted=0, skipped=0;
    unsigned depth;
    ofstream unresolved;
    void walk(Sketch& sk, const string& k, int id, unsigned left) {
        if (found.contains(k)) return;
        Replay replay{{},{}};
        Start root;
        try {root=follow(k,replay);} catch(const runtime_error&) {
            ++skipped;return;
        }
        auto b=root.board;
        auto& node=sk.nodes.at(id);
        sk.output.clear();
        sk.fuel=unsigned(min<size_t>(150000,8*sk.nodes.size()+80));
        if(sk.write(b,id)) {
            try {
                auto p=verify(k,sk.output);
                if(p.win==node.win) {
                    retain(found,k,move(p));++adapted;return;
                }
            } catch(const runtime_error&) {}
        }
        auto moves=legal(b);
        if (!left || !moves.count || node.edges.empty()) {
            unresolved<<k<<'\n';return;
        }
        bool used=false;
        for(int i=0;i<moves.count;i++) {
            auto u=Replay::uci(moves.items[i]);
            bool hit=false;
            for(auto& edge:node.edges) if(u==edge.move) {
                walk(sk,k+u,edge.next,left-1);used=hit=true;break;
            }
            if(!hit&&!node.win)unresolved<<k+u<<'\n';
        }
        if(node.win&&!used) {
            if(moves.count==1)
                walk(sk,k+Replay::uci(moves.items[0]),node.edges.front().next,left-1);
            else unresolved<<k<<'\n';
        }
    }
    void apply(const string& k, const Proof& p) {
        try {
            auto copy=verify(k,p.json);
            if(copy.win==p.win) {
                retain(found,k,move(copy));++exact;return;
            }
        } catch(const runtime_error&) {}
        Sketch sketch(p);
        walk(sketch,k,0,depth);
    }
};
}
int main(int argc,char** argv)try {
    if(argc!=5)throw runtime_error("usage: borrow FROM TO DEPTH OPEN < input.tsv");
    string src=argv[1],dst=argv[2];
    for(auto& k:{src,dst}) {Replay path{{},{}};follow(k,path);}
    Borrow task;
    task.depth=stoul(argv[3]);
    if(task.depth>12) throw runtime_error("depth must be in 0..12");
    task.unresolved.open(argv[4]);
    string line;
    size_t total=0;
    while(getline(cin,line)) {
        auto tab=line.find('\t');
        if(tab==string::npos)throw runtime_error("bad row");
        auto key=line.substr(0,tab);
        if(!key.starts_with(src))continue;
        ++total;
        auto p=verify(key,line.substr(tab+1));
        task.apply(dst+key.substr(src.size()),p);
    }
    for(auto& [key,p]:task.found)cout<<key<<'\t'<<p.json<<'\n';
    cerr<<total<<'\t'<<task.exact<<'\t'<<task.adapted<<'\t'<<task.skipped<<'\t'<<task.found.size()<<'\n';
    if(!total||!cin.eof()||!task.unresolved.flush()||!cout.flush())throw runtime_error("incomplete input/output");
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
