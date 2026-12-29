// Reconstruct from move one. A Black strategy stream supplies a move only
// on first visiting a Black decision. White replies are always exhaustive.
#define ANTICHESS_CHECK_LIBRARY
#include "../../../check.cpp"
#include "replay.hpp"
int main(int argc,char** argv) try {
    if (argc != 3) throw runtime_error("usage: path KEY stream.dag | path KEY --siblings");
    string key(argv[1]);
    if (string_view(argv[2]) == "--siblings") {
        Replay prefix{{},{}};
        follow(key,prefix);
        size_t end = 1;
        for (const auto& p : prefix.path) {
            auto before = key.substr(0,end);
            auto moves = legal(p);
            for (int i=0;i<moves.count;++i) {
                auto next = before + Replay::uci(moves.items[i]);
                if (key.starts_with(next)) end = next.size();
                else if (!p.side) std::cout << before << '\t' << next << '\n';
            }
            if (before.size() == end) throw runtime_error("missing move");
        }
        if (end != key.size()) throw runtime_error("bad path");
        return std::cout.flush() ? 0 : 1;
    }
    replayBlack(key,argv[2],std::cout);
    return std::cout.flush() ? 0 : 1;
} catch(const std::exception& e) {
    std::cerr << e.what() << '\n';
    return 1;
}
