// Test the serialized model on unseen material using the public C++ interface.
#include "oracle.hpp"
#include "../../src/fen.hpp"
#include <iostream>
#include <map>
#include <set>
#include <tuple>

using namespace anti;
struct Bin {
    int n = 0, hits = 0;
    double confidence = 0;
};

int main(int argc, char** argv) {
    if (argc != 2) throw std::runtime_error("audit model.txt <sample.tsv");
    Oracle model(argv[1]);
    std::map<std::string, int> materials;
    std::set<std::string> seen;
    std::map<std::pair<int, int>, Bin> bins;
    std::string mat, fen;
    int split, actual;
    while (std::cin >> split >> actual >> mat && std::getline(std::cin, fen)) {
        auto [it, inserted] = materials.emplace(mat, split);
        if (!inserted && it->second != split)
            throw std::runtime_error("training and evaluation material overlap");
        if (!seen.insert(fen).second)
            throw std::runtime_error("duplicate board");
        if (split == 0) continue;
        Position p = parse(fen);
        Position flip{};
        flip.side = 1 - p.side;
        for (int i = 0; i < 64; ++i) {
            if (p.squares[i]) flip.squares[i ^ 56] = p.squares[i] ^ 8;
        }
        auto a = model.predict(p);
        auto b = model.predict(Board(flip));
        if (!(std::abs(1 - a.win - a.draw - a.loss) < 1e-5f &&
              std::abs(a.win - b.win) < 1e-5f &&
              std::abs(a.draw - b.draw) < 1e-5f &&
              std::abs(a.loss - b.loss) < 1e-5f))
            throw std::runtime_error("probability or color symmetry failed");
        std::array probs{a.win, a.draw, a.loss};
        auto best = std::max_element(probs.begin(), probs.end());
        auto& bin = bins[{split, std::min(9, int(10 * *best))}];
        bin.hits += (best - probs.begin() == actual);
        bin.confidence += *best;
        ++bin.n;
    }
    if (!std::cin.eof() || bins.empty()) throw std::runtime_error("bad data");
    std::cout << "split,lower_bound,rows,correct,confidence,accuracy\n";
    for (auto [key, b] : bins)
        std::cout << key.first << ',' << key.second / 10. << ',' << b.n << ','
                  << b.hits << ',' << b.confidence / b.n << ','
                  << double(b.hits) / b.n << '\n';
}
