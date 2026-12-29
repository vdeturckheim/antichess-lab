#pragma once
// The caller includes the full-history checker first.
#define CERT_LIBRARY
#include "../../../../hard-search/check-dag.cpp"
namespace {
void replayBlack(const string& key, const string& path, std::ostream& out) {
    Replay prefix{{},{}};
    const auto root = follow(key,prefix);
    std::ifstream file(path);
    if (!file) throw runtime_error("missing strategy");
    cert::Replay dag{file};
    auto result = dag.verify(root.board,root.clock);
    if (prefix.path.size()+result.height > 512) throw runtime_error("strategy too deep");
    // Conservative repetition rule, including any expired ep right.
    for (auto p : prefix.path) {
        p.ep=-1;
        if (dag.states.contains(cert::identity(p))) throw runtime_error("prefix overlap");
        // A pawn double push cannot be undone, but also reject a hit with EP.
        for (int f=0; f<8; ++f) {
            p.ep = (p.side ? 16 : 40) + f;
            if (dag.states.contains(cert::identity(p))) throw runtime_error("prefix ep overlap");
        }
    }
    out << key << '\t' << (root.board.side ? 1 : -1)
              << '\t' << result.size << '\t' << dag.states.size() << '\t' << dag.choices
              << '\t' << result.height << '\t' << dag.maxQuiet << '\n';
    if (!out) throw runtime_error("strategy report write failed");
}
}
