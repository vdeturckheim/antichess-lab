// Audit a partial proof from its boundary. Never assume an open leaf wins.
#define ANTICHESS_COMBINE_LIBRARY
#include "bench/deterministic/combine/combine.cpp"
using namespace std;
namespace {
constexpr string_view root="xc2c4b8c6d2d4";
struct Entry {
    bool leaf=false, gap=false;
    set<string> moves;
};
map<string,Entry> tree;
void ingest(const char *file,bool pending) {
    ifstream f(file);
    string line;
    while(getline(f,line)) {
        auto tab=line.find('\t');
        auto k=line.substr(0,tab);
        if(!k.starts_with(root) || pending!=(tab==string::npos) || tree[k].leaf)
            throw runtime_error("invalid boundary");
        Replay r{{},{}};
        auto s=follow(k,r);
        if(!pending) {
            auto proof=verify(k,line.substr(tab+1));
            if(proof.win!=bool(s.board.side))throw runtime_error("wrong winner");
        } else {
            bool opp=false;
            for(auto pc:s.board.squares)if(pc&&anti::color(pc)!=s.board.side)opp=true;
            if(!opp||!legal(s.board).count)throw runtime_error("terminal gap");
        }
        tree[k].leaf=true;
        tree[k].gap=pending;
        while(k!=root) {
            size_t n=k.back()>='1' && k.back()<='8'?4:5;
            if(k.size()<root.size()+n)throw runtime_error("prefix split");
            auto move=k.substr(k.size()-n);
            k.resize(k.size()-n);
            tree[k].moves.insert(move);
        }
    }
    if(!f.eof()||f.bad())throw runtime_error("input failure");
}
}

int main(int argc,char **argv)try{
    if(argc!=3)throw runtime_error("audit SUPPORT OPEN");
    ingest(argv[1],false);
    ingest(argv[2],true);
    if(!tree.contains(string(root)))throw runtime_error("empty");
    for(auto &[key,n]:tree) {
        if(n.leaf!=n.moves.empty())throw runtime_error("overlapping boundary");
        if(!n.leaf) {
            Replay r{{},{}};
            auto p=follow(key,r);
            auto moves=legal(p.board);
            set<string> allowed;
            for(int i=0;i<moves.count;++i)allowed.insert(Replay::uci(moves.items[i]));
            if(p.board.side) {
                if(n.moves.size()!=1||!allowed.contains(*n.moves.begin()))
                    throw runtime_error("missing Black decision at "+key);
            } else if(n.moves!=allowed)throw runtime_error("missing White reply at "+key);
        }
        if(!n.leaf||n.gap)cout<<key<<'\n';
    }
    if(!cout)throw runtime_error("output failed");
} catch (const exception &e){cerr<<e.what()<<'\n';return 1;}
