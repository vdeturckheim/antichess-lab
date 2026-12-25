// Deduplicate trials by exact placement, turn, ep and halfmove clock.
#include "../../src/fen.hpp"
#include <algorithm>
#include <array>
#include <fstream>
#include <iostream>
#include <map>
#include <set>
#include <vector>
using namespace anti;
struct Root {
  Position p;
  int clock;
};
struct Count {
  size_t runs = 0, expanded = 0;
  std::set<std::string> queried, black, white;
  void add(std::string key, int side, size_t work) {
    ++runs;
    expanded += work;
    queried.insert(key);
    if (side == 1)
      black.insert(key);
    if (!side)
      white.insert(key);
    if (black.count(key) && white.count(key))
      throw std::runtime_error("inconsistent outcomes");
  }
  void print(std::string row) {
    std::cout << row << ',' << runs << ',' << queried.size() << ','
              << black.size() << ',' << white.size() << ','
              << (queried.size() - black.size() - white.size()) << ','
              << expanded << '\n';
  }
};
std::string uci(Move m) {
  std::string s{char('a' + m.from % 8), char('1' + m.from / 8),
                char('a' + m.to % 8), char('1' + m.to / 8)};
  if (m.promotion)
    s.push_back(" pnbrqk"[m.promotion]);
  return s;
}
int main(int argc, char **argv) try {
  if (argc != 3)
    throw std::runtime_error("inventory tests/harder.fen trials.csv");
  std::vector<Root> roots(1);
  std::ifstream fen(argv[1]), csv(argv[2]);
  std::string s, t;
  while (std::getline(fen, s)) {
    Root r{parse(s), 0};
    std::istringstream fields(s);
    if (!(fields >> t >> t >> t >> t >> r.clock))
      throw std::runtime_error("missing clock");
    roots.push_back(r);
  }
  std::map<unsigned, Count> byRoot;
  Count total;
  if (!std::getline(csv, s))
    throw std::runtime_error("missing header");
  while (std::getline(csv, s)) {
    std::istringstream row(s);
    std::array<std::string, 18> fields;
    for (auto &field : fields)
      if (!std::getline(row, field, ','))
        throw std::runtime_error("bad row");
    if (std::getline(row, t, ','))
      throw std::runtime_error("trailing field");
    unsigned id = std::stoul(fields[0]);
    auto [p, clock] = roots.at(id);
    std::istringstream prefix(fields[6]);
    while (prefix >> t) {
      auto legalMoves = legal(p);
      int k = 0;
      while (k < legalMoves.count && uci(legalMoves.items[k]) != t)
        ++k;
      if (k == legalMoves.count)
        throw std::runtime_error("invalid path: " + fields[6]);
      auto move = legalMoves.items[k];
      clock = kind(p.squares[move.from]) == Pawn || p.squares[move.to]
                  ? 0
                  : clock + 1;
      p = play(p, move);
    }
    static_assert(sizeof(Position) == 66);
    std::string key(reinterpret_cast<const char *>(&p), sizeof p);
    key += std::to_string(clock);
    int side = fields[7] == "win"    ? p.side
               : fields[7] == "loss" ? 1 - p.side
                                     : -1;
    if ((side < 0) != (fields[8] == "0"))
      throw std::runtime_error("invalid replay count");
    auto work = std::stoull(fields[9]);
    byRoot[id].add(key, side, work);
    total.add(key, side, work);
  }
  std::cout << "root,runs,distinct,black_wins,white_wins,unresolved,expanded\n";
  for (auto &[row, c] : byRoot)
    c.print(std::to_string(row));
  total.print("all");
} catch (const std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
