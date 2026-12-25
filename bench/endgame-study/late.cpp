// CPU cross-check for late four-piece decisions. Enumerate all play
// through the next reset and read only three-piece continuations.
// Invoke with a raw Atlas 2 directory, a class, and a quoted FEN.
#include "../../src/fen.hpp"
#include <algorithm>
#include <array>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>
using namespace anti;
std::array<int, 4> men;
std::vector<int16_t> ranks(2 * 65 * 65 * 65 * 65);
int lookup(Position p) {
  int key = p.side, mul = 2;
  for (int pc : men) {
    auto it = std::find(p.squares, p.squares + 64, pc);
    key += mul * (it - p.squares);
    if (it != p.squares + 64)
      *it = 0;
    mul *= 65;
  }
  if (std::any_of(p.squares, p.squares + 64, [](auto x) { return x != 0; }))
    throw std::runtime_error("wrong material");
  return ranks[key];
}
int solve(const Position &p, int clock, bool verbose = false) {
  auto moves = legal(p);
  if (!moves.count)
    return 1;
  bool draw = false;
  int best = 32767, worst = 0;
  for (int j = 0; j < moves.count; ++j) {
    auto m = moves.items[j];
    auto q = play(p, m);
    int z = p.squares[m.to] ? lookup(q) : clock == 99 ? 0 : solve(q, clock + 1);
    if (verbose) {
      auto sq = [](int i) {
        return std::string{char('a' + i % 8), char('1' + i / 8)};
      };
      std::cout << sq(m.from) << sq(m.to) << "," << -lookup(q) << "," << -z
                << "\n";
    }
    if (!z)
      draw = true;
    if (z < 0)
      best = std::min(best, -z);
    else
      worst = std::max(worst, z);
  }
  return best < 32767 ? best + 1 : draw ? 0 : -worst - 1;
}
int main(int argc, char **argv) try {
  if (argc != 4)
    throw std::runtime_error("usage: late DIR MATERIAL 'FEN'");
  std::string m = argv[2], letters = "  NBRQK";
  auto split = m.find('v');
  if (m.size() != 5 || (split != 2 && split != 3))
    throw std::runtime_error("invalid class");
  for (int j = 0; j < 4; ++j) {
    int k = split == 2 ? (j % 2) * 3 + j / 2 : j == 0 ? 0 : j == 1 ? 4 : j - 1;
    auto pc = letters.find(m[k]);
    if (pc < Knight || pc > King)
      throw std::runtime_error("expected pawnless class");
    men[j] = int(pc) + (k > int(split) ? 8 : 0);
  }
  std::ifstream f(std::string(argv[1]) + "/" + m + ".i16", std::ios::binary);
  if (!f.read(reinterpret_cast<char *>(ranks.data()), ranks.size() * 2) ||
      f.peek() != EOF)
    throw std::runtime_error("invalid Atlas file");
  Position p = parse(argv[3]);
  std::istringstream input(argv[3]);
  std::string s;
  int h;
  if (!(input >> s >> s >> s >> s >> h) || h < 94 || h > 99 || p.ep != -1 ||
      std::count(p.squares, p.squares + 64, 0) != 60)
    throw std::runtime_error("need four pieces, clock 94-99, no en passant");
  int base = lookup(p);
  std::cout << "move,unclocked,clocked\n";
  int v = solve(p, h, true);
  auto plies = [](int n) { return n > 0 ? n - 1 : n < 0 ? n + 1 : 0; };
  std::cout << "optimal," << plies(base) << "," << plies(v) << "\n";
} catch (const std::exception &e) {
  std::cerr << e.what() << "\n";
  return 1;
}
