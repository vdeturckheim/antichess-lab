// Bound voluntary moves instead of plies. Material falls on every mandatory
// capture. A turn with a choice of captures still requires all opposing moves.
#define ANTICHESS_COMBINE_LIBRARY
#include "../../../combine/combine.cpp"
#include "../../book.hpp"
#include <fstream>
#include <unordered_set>
#include <filesystem>
using namespace std;
namespace {
struct Stats {
    size_t visits=0, quiet=0, omitted=0, hits=0, raised=0;
};
struct Layer {
    ledger::Library db;
    ofstream parents{"parents"}, fringe{"fringe"}, hits{"used"}, raised{"raised"}, gaps{"omitted"};
    unordered_set<string> seen;
    Stats s;
    size_t left, plies=256;
    optional<Proof> visit(const string &k, unsigned remaining, size_t ply=0) {
        if(!left){++s.omitted;gaps<<k<<"\tlimit\n";return {};}
        --left;++s.visits;
        Replay prefix{{},{}};
        Start start;
        try{start=follow(k,prefix);}
        catch(const runtime_error &e){
            string msg=e.what();
            if(msg!="prefix repetition"&&msg!="prefix draw risk"&&msg!="prefix too deep")throw;
            ++s.omitted;gaps<<k<<'\t'<<msg<<'\n';return {};
        }
        Position b=start.board;
        if(auto hit=db.find(k,b)){
            ++s.hits;
            hits<<k<<'\t'<<hit->json<<'\n';
            return Proof{hit->sign==1,hit->nodes,move(hit->json)};
        }
        auto moves=legal(b);
        bool other=false;
        int pieces=0;
        for(auto p:b.squares)if(p){++pieces;if(color(p)!=b.side)other=true;}
        bool terminal=!other || !moves.count;
        if(!terminal) {
            auto m=moves.items[0];
            bool capture=b.squares[m.to] ||
                (kind(b.squares[m.from])==Pawn && m.to==b.ep && m.from%8!=m.to%8);
            if(!capture||ply>=plies){
                if(!remaining||ply>=plies){
                    ++s.quiet;
                    // Deduplication here only saves requests. A win never moves
                    // between histories until db.find replays it again.
                    bool fresh=seen.insert(ledger::identity(b)).second;
                    fringe<<k<<'\t'<<pieces<<'\t'<<moves.count<<'\t'<<int(b.side)<<'\t'<<fresh<<'\n';
                    return {};
                }
                --remaining;
            }
        }
        parents<<k<<'\n';
        Store children;
        if(!terminal)for(int i=0;i<moves.count;++i){
            string h=k+Replay::uci(moves.items[i]);
            if(auto q=visit(h,remaining,ply+1)){
                bool win=!q->win;
                children.emplace(h,move(*q));
                if(win)break;
            }
        }
        auto answer=compose(k,children);
        if(answer){
            ++s.raised;
            raised<<k<<'\t'<<answer->json<<'\n';
        }
        return answer;
    }
};
}
int main(int argc,char **argv)try{
    if(argc!=5&&argc!=6)throw runtime_error("layer BOOK QUIET_MOVES LIMIT FRESH_DIR [MAX_PLY] < roots");
    auto path=filesystem::canonical(argv[1]);
    auto depth=stoul(argv[2]), n=stoul(argv[3]);
    if(depth>12||!n||!filesystem::create_directory(argv[4]))throw runtime_error("budget or output");
    filesystem::current_path(argv[4]);
    Layer l{ledger::Library(path.string())};
    if(argc==6)l.plies=stoul(argv[5]);
    string root;
    set<string> roots;
    while(cin>>root) {
        if(!roots.insert(root).second)throw runtime_error("duplicate root");
        l.left=n;l.s={};
        auto v=l.visit(root,depth);
        const auto &s=l.s;
        cout<<root<<'\t'<<(v?(v->win?1:-1):0)<<'\t'<<s.visits<<'\t'<<s.hits<<'\t'<<s.raised
            <<'\t'<<s.quiet<<'\t'<<s.omitted<<endl;
    }
    if(!cin.eof()||roots.empty()||!cout.flush())throw runtime_error("bad input");
    for(auto f:{&l.parents,&l.fringe,&l.hits,&l.raised,&l.gaps})if(!f->flush())throw runtime_error("write failed");
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
