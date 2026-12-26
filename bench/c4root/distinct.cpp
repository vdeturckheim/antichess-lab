// Deduplicate only if the en passant right cannot affect legal moves.
// Replay each reused strategy from its actual FEN, including its clock.
#include "../../src/fen.hpp"
#include <iostream>
#include <map>
#include <string>
using namespace anti;
int main() {
  std::map<std::string, unsigned> seen;
  std::string path, fen;
  while (std::getline(std::cin, path, '\t') && std::getline(std::cin, fen)) {
    auto p = parse(fen);
    if (p.ep >= 0) {
      auto moves = legal(p);
      bool possible = false;
      for (int i = 0; i < moves.count; ++i) {
        auto m = moves.items[i];
        possible |= m.to == p.ep && kind(p.squares[m.from]) == Pawn;
      }
      if (!possible) p.ep = -1;
    }
    static_assert(sizeof(Position) == 66);
    auto [it, fresh] = seen.emplace(std::string(reinterpret_cast<const char*>(&p), sizeof p), seen.size()+1);
    if (fresh) std::cout << path << '\t' << fen << '\n';
    std::cerr << path << '\t' << fen << '\t' << it->second << '\n';
  }
}
