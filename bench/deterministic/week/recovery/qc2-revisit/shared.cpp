#include <optional>
#include <unordered_set>
// Check a single White stream after many histories. Require identical
// endpoint state and clock. Retain every history's repetition exclusions.
// The bitboard verifier uses the longest prefix for its depth budget.
#ifdef BITS
#include "verifybits.inc"
#else
#include "verify.inc"
#endif

int main(int argc,char **argv) try {
    if (argc != 2) throw std::runtime_error("usage: shared STREAM < keys");
    std::string key;
    std::vector<std::string> keys;
    std::unordered_set<std::string> seen;
    size_t longest=0;
#ifdef BITS
    Independent replay;
    std::optional<State> start;
#else
    std::ifstream moves(argv[1]);
    cert::check(bool(moves),"missing strategy");
    cert::Replay replay{moves};
    std::optional<anti::Position> start;
    std::vector<anti::Position> avoid;
#endif
    while (std::getline(std::cin,key)) {
        if (!key.ends_with("e2e1k") || !seen.insert(key).second)
            throw std::runtime_error("invalid or duplicate king promotion");
        keys.push_back(key);
#ifdef BITS
        Audit history{{},{}};
        auto pos=history.start(key);
        require(!pos.board.turn && !pos.quiet && pos.board.ep<0);
        if (!start) start=pos;
        require(bytes(start->board)==bytes(pos.board));
        for(const auto &p:history.path) replay.prefix.insert(bytes(p,true));
#else
        Replay history{{},{}};
        auto pos=follow(key,history);
        cert::check(!pos.board.side && !pos.clock && pos.board.ep<0,"unexpected turn or clock");
        if (!start) start=pos.board;
        cert::check(cert::identity(*start)==cert::identity(pos.board),"different endpoint");
        for(const auto &p:history.path) avoid.push_back(p);
#endif
        longest=std::max(longest,history.path.size());
    }
    if (!std::cin.eof() || std::cin.bad() || keys.empty())
        throw std::runtime_error("history list");
#ifdef BITS
    replay.in.open(argv[1]);
    require(bool(replay.in));
    const auto& result=replay.walk(*start,int(longest));
    replay.checkEp();
    require(replay.in.peek()==EOF && !replay.in.bad());
    auto states=replay.memo.size();
#else
    auto result=replay.verify(*start,0);
    cert::check(longest+result.height<=512,"full path too long");
    for(auto p:avoid)for(int ep=-1;ep<64;ep++) {
        p.ep=ep;
        cert::check(!replay.states.contains(cert::identity(p)),"repeated prefix");
    }
    auto states=replay.states.size();
#endif
    for(const auto& k:keys)
        std::cout<<k<<"\t1\t"<<decimal(result.size)<<'\t'<<states<<'\t'
                 <<replay.choices<<'\t'<<result.height<<'\n';
    return !std::cout.flush();
} catch(const std::exception &e) {
    std::cerr<<e.what()<<'\n';
    return 1;
}
