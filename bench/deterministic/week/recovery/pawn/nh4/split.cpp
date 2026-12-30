// Emit one UCI choice per distinct nonterminal White state. The independent
// DAG checkers validate the complete strategy at the actual opening prefix.
#include "profile.inc"
#define CERT_WIDE
#define CERT_LIBRARY
#include "white.inc"
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"

namespace {
struct Stream {
    Compact& search;
    std::unordered_map<std::string,std::string> moves;
    std::unordered_map<U,unsigned> expanded;
    std::unordered_map<std::string,unsigned> heights;
    std::unordered_set<std::string> emitted;

    unsigned collect(U id,Position p) {
        const auto& n=search.tree[id];
        cert::check(n.solved() && !n.excluded() && bool(n.pn)==bool(p.side),"unproved edge");
        if(!n.first)return 0;
        auto [it,fresh]=expanded.try_emplace(n.first,0);
        if(!fresh){
            cert::check(it->second!=0,"active source cycle");
            return it->second;
        }
        unsigned height=0;
        for(U c=n.first;c;c=search.tree[c].next) {
            const auto& child=search.tree[c];
            if(!p.side && child.dn)continue;
            auto m=child.get();
            height=std::max(height,1+collect(c,play(p,m)));
            // Only replace a transposed strategy with one of smaller
            // height, so every emitted edge strictly decreases rank.
            if(!p.side){
                auto key=cert::identity(p);
                auto& previous=heights[key];
                if(!previous || height<previous){
                    moves[key]=cert::code(m);
                    previous=height;
                }
            }
            if(!p.side)break;
        }
        cert::check(height!=0,"missing solved child");
        return expanded[n.first]=height;
    }
    void emit(Position p,std::ostream& stream){
        auto key=cert::identity(p);
        if(!emitted.insert(key).second)return;
        auto options=legal(p);
        bool other=false;
        for(auto pc:p.squares)if(pc && color(pc)!=p.side)other=true;
        if(!other || !options.count)return;
        if(!p.side){
            auto& choice=moves.at(key);
            stream<<choice<<'\n';
            int j=0;
            while(j<options.count && cert::code(options.items[j])!=choice)++j;
            cert::check(j<options.count,"illegal choice");
            options.items[0]=options.items[j];
            options.count=1;
        } else {
            std::sort(options.items,options.items+options.count,
                [](Move a,Move b){return cert::code(a)<cert::code(b);});
        }
        for(int i=0;i<options.count;++i)emit(play(p,options.items[i]),stream);
    }
};
}
int main(int argc,char** argv)try{
    cert::check(argc==5,"split HISTORY SLOTS PROFILE SCALE");
    auto slots=std::stoul(argv[2]),scale=std::stoul(argv[4]);
    cert::check(slots && slots<=250000000 && scale<=32,"budget");
    Replay history{{},{}};
    auto root=follow(argv[1],history);
    Compact search(slots,22,scale,0);
    search.target=0;
    search.profile=std::stoi(argv[3]);
    search.cutoff=90;
    search.filterBishops=true;
    search.visit(1,Board(root.board),infinity,infinity,0);
    std::cerr<<"expanded "<<search.expanded<<" used "<<search.used<<'\n';
    Stream exporter{search};
    exporter.collect(1,root.board);
    std::stringstream output;
    exporter.emit(root.board,output);
    cert::Replay verifier{output};
    auto result=verifier.verify(root.board,root.clock);
    cert::check(history.path.size()+result.height<=512,"prefix depth");
    for(auto q:history.path){
        for(int ep=-1;ep<64;++ep){
            q.ep=ep;
            cert::check(!verifier.states.contains(cert::identity(q)),"repeated prefix");
        }
    }
    std::cout<<output.str();
    cert::check(bool(std::cout.flush()),"write failure");
}catch(const std::exception& e){std::cerr<<e.what()<<'\n';return 1;}
