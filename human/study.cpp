#include <cstdlib>
// Collect human decision counts only during successful certificate replay.
#include "../src/fen.hpp"
#include <algorithm>
#include <iostream>
#include <set>
#include <vector>
struct Study {
  std::set<std::string> instructions;
  std::vector<std::string> cards;
  void drill() const {
    int score = 0, total = 0;
    for (const auto &key : cards) {
      std::cout << "\n   a b c d e f g h\n";
      for (int y = 7; y >= 0; --y) {
        std::cout << y + 1 << "  ";
        for (int x = 0; x < 8; ++x)
          std::cout << ".PNBRQK..pnbrqk"[int(key[8*y+x])] << ' ';
        std::cout << '\n';
      }
      std::cout << (key[64] ? "Black" : "White") << " to move (UCI, ? to reveal, q to quit) ";
      std::string guess;
      if (!(std::cin >> guess) || guess == "q") break;
      const auto answer = key.substr(66);
      ++total;
      score += guess == answer;
      std::cout << (guess == answer ? "Correct" : "Proof move " + answer)
                << "  " << score << "/" << total << "\n";
    }
  }
  std::vector<size_t> counts{0};
  std::vector<std::string> line;
  std::string reply;
  size_t hardest = 0, longest = 0;
  void visit(const anti::Position &p, const std::string &move, bool winner,
             int legal, size_t depth) {
    counts.resize(depth);
    line.resize(depth - 1);
    if (depth == 1) reply = move;
    bool decision = winner && legal > 1;
    counts.push_back(counts.back() + decision);
    hardest = std::max(hardest, counts.back());
    longest = std::max(longest, depth);
    if (decision) {
      std::string key(reinterpret_cast<const char *>(p.squares), 64);
      key += char(p.side);
      key += char(p.ep);
      if (!instructions.insert(key + move).second) return;
      if (std::getenv("DRILL")) cards.push_back(key + move);
      if (std::getenv("CARDS")) {
        for (auto &m : line) std::cerr << m << ' ';
        std::cerr << "-> " << move << '\n';
      }
    }
    line.push_back(move);
  }
  void report(size_t nodes) const {
    if (std::getenv("DRILL")) drill();
    std::cout << reply << ',' << nodes << ',' << instructions.size() << ','
              << hardest << ',' << longest << '\n';
  }
};
#define HUMAN_STUDY
#include "../tests/replay.cpp"
