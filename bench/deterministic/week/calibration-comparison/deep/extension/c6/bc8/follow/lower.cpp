// Extend each unique table exit of an existing proposal with a tiny
// independent DFPN attempt. A suffix can be accepted only after the
// ordinary completion and two history-sensitive verifiers succeed.
#include <sstream>

int main(int argc, char** argv) try {
    if (argc != 4) throw std::runtime_error("usage: lower FROM TO SLOTS <plan >extended");
    unsigned from=number(argv[1], 4, 6);
    pilot_limit=number(argv[2], 3, from-1);
    unsigned budget=number(argv[3], 1, 10000000);
    unsigned side=pilotSide();
    std::string line;
    std::vector<std::string> leaves;
    std::unordered_set<std::string> seen;
    size_t steps=0, solved=0, choices=0, rejected=0;
    while(std::getline(std::cin,line)){
        Replay hist{{},{}};
        auto p=follow(line,hist);
        Board b(p.board);
        unsigned men=__builtin_popcountll(b.side[0]|b.side[1]);
        if(men>pilot_limit && men<=from && b.side[0] && b.side[1] &&
           seen.emplace(Extract::identity(p.board)).second)
           leaves.push_back(line);
        std::cout<<line<<'\n';
    }
    if (!std::cin.eof() || !getenv("WDL") || !getenv("WDL_PIECES"))
        throw std::runtime_error("missing plan or WDL configuration");
    for(auto& history : leaves){
        Replay r{{},{}};
        auto p=follow(history,r);
        Compact sub(budget, 11, 4, 0);
        sub.profile=14;sub.cutoff=90;sub.filterBishops=true;sub.target=side;
        sub.visit(1, Board(p.board), infinity, infinity, 0);
        steps+=sub.expanded;
        auto& n=sub.tree[1];
        if(!n.solved() || n.excluded() || (!n.pn) != (unsigned(p.board.side)==side)) continue;
        Extract out{sub};
        out.graph(1,p.board);
        out.reduce();
        if(!out.nodes.at(0).solved){ ++rejected; continue; }
        out.write(0,p.board,history);
        ++solved;
        choices+=out.choices;
    }
    std::cerr<<leaves.size()<<'\t'<<solved<<'\t'<<rejected<<'\t'<<steps<<'\t'<<choices<<'\n';
    return !std::cout.flush();
} catch(const std::exception& e) {
    std::cerr<<e.what()<<'\n';
    return 1;
}
