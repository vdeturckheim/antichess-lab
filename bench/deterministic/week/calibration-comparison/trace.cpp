#define SPLIT_LIBRARY
#include "bench/deterministic/week/shortcut/split.cpp"
int main(int argc, char** argv) try {
    if(argc!=2) throw std::runtime_error("usage: trace METRICS");
    std::ofstream out(argv[1]);
    out<<std::setprecision(8);
    std::string k;
    U cap, profile, scale, side;
    while(std::cin>>k>>cap>>profile>>scale>>side) {
        Replay history{{},{}};
        auto root=follow(k,history);
        if(root.board.side) throw std::runtime_error("need White move");
        const auto m=legal(root.board);
        const Board b(root.board);
        auto start=std::chrono::steady_clock::now();
        Compact s(cap,21,scale,0);
        s.target=side;
        s.cutoff=90;
        s.profile=profile;
        s.filterBishops=true;
        s.visit(1,b,infinity,infinity,0);
        double sec=std::chrono::duration<double>(std::chrono::steady_clock::now()-start).count();
        const auto &n=s.tree[1];
        std::ostringstream gap;
        Split fr{s,gap,0};
        fr.walk(1,k,root.board,0);
        auto i=fr.select(n);
        out<<k<<' '<<cap<<' '<<profile<<' '<<scale<<' '<<side<<' '<<m.count<<' '
           <<n.pn<<' '<<n.dn<<' '<<n.excluded()<<' '<<fr.kept<<' '<<s.expanded<<' '
           <<s.used<<' '<<n.pending<<' '<<s.exclusions<<' '<<(i?uci(s.tree[i].get()):"-")
           <<' '<<sec<<'\n';
        if(!out.flush()) throw std::runtime_error("trace write error");
    }
    if(!std::cin.eof()||!std::cout.flush()) throw std::runtime_error("trace I/O error");
} catch(const std::exception &e){std::cerr<<e.what()<<'\n';return 1;}
