// Independent array-based verifier for depth-first Black strategy streams.
// Reads UCI choices only. No search graph, hashes or child links supplied.
#include "../../src/fen.hpp"
#include <algorithm>
#include <cstring>
#include <fstream>
#include <iostream>
#include <limits>
#include <unordered_map>
#include <unordered_set>
#include <vector>

namespace cert {
using namespace anti;

#ifdef CERT_WIDE
using TreeSize = __uint128_t;
#else
using TreeSize = uint64_t;
#endif
struct Stats {
  TreeSize size = 0;
  int height = 0, quiet = 0;
  Move choice{};
};
void check(bool ok, const char *msg) {
  if (!ok)
    throw std::runtime_error(msg);
}
std::string code(Move m) {
  std::string s{char('a' + m.from % 8), char('1' + m.from / 8),
                char('a' + m.to % 8), char('1' + m.to / 8)};
  if (m.promotion)
    s += " pnbrqk"[m.promotion];
  return s;
}
std::string identity(const Position &p) {
  static_assert(sizeof(Position) == 66);
  return {reinterpret_cast<const char *>(&p), sizeof p};
}
bool zero(const Position &p, Move m) {
  return kind(p.squares[m.from]) == Pawn || p.squares[m.to];
}
struct Replay {
  std::istream &stream;
  std::unordered_map<std::string, Stats> states;
  std::vector<Position> ep;
  size_t choices = 0;
  int maxQuiet = 0;
  Stats visit(Position p, int depth = 0) {
    check(depth <= 512, "depth");
    auto [it, added] = states.try_emplace(identity(p));
    Stats &entry = it->second;
    if (!added) {
      check(entry.size > 0, "cycle");
      return entry;
    }
    if (p.ep >= 0)
      ep.push_back(p);
    bool enemy = false;
    for (auto pc : p.squares)
      if (pc && color(pc) != p.side)
        enemy = true;
    auto moves = legal(p);
    Stats result{1};
    if (!enemy || !moves.count) {
      check(enemy == bool(p.side), "White terminal win");
      return entry = result;
    }
#ifndef CERT_EXACT_QUIET
    result.quiet = 1;
#endif
    if (p.side) {
      std::string text;
      check(bool(std::getline(stream, text)), "missing Black move");
      int j = 0;
      while (j < moves.count && text != code(moves.items[j]))
        ++j;
      check(j < moves.count, "illegal Black move");
      ++choices;
      result.choice = moves.items[0] = moves.items[j];
      moves.count = 1;
    } else {
      std::sort(moves.items, moves.items + moves.count,
                [](Move a, Move b) { return code(a) < code(b); });
    }
    for (int j = 0; j < moves.count; j++) {
      auto m = moves.items[j];
      auto child = visit(play(p, m), depth + 1);
      check(child.size <= std::numeric_limits<TreeSize>::max() - result.size,
            "size overflow");
      result.size += child.size;
      result.height = std::max(result.height, 1 + child.height);
      if (!zero(p, m))
        result.quiet = std::max(result.quiet, 1 + child.quiet);
    }
    check(result.quiet <= 99, "quiet draw risk");
    check(result.height <= 512, "length");
    maxQuiet = std::max(maxQuiet, result.quiet);
    return entry = result;
  }
  // Different EP bytes can describe the same pieces and side. A return
  // to an EP position with EP cleared can use only reversible moves.
  void noRepeat(Position p, const std::string &target,
                std::unordered_set<std::string> &seen) const {
    auto key = identity(p);
    check(key != target, "repeated board after loss of en passant");
    if (!seen.insert(key).second)
      return;
    auto &state = states.at(key);
    if (!state.height)
      return;
    auto moves = legal(p);
    if (p.side) {
      moves.count = 1;
      moves.items[0] = state.choice;
    }
    for (int i = 0; i < moves.count; i++) {
      auto m = moves.items[i];
      if (!zero(p, m))
        noRepeat(play(p, m), target, seen);
    }
  }
  Stats verify(Position root, int clock) {
    auto result = visit(root);
    check(stream.peek() == EOF && !stream.bad(), "trailing or invalid data");
    check(clock >= 0 && (!result.quiet || clock <= 99 - result.quiet),
          "root clock");
    for (auto p : ep) {
      Position q = p;
      q.ep = -1;
      auto target = identity(q);
      if (states.contains(target)) {
        std::unordered_set<std::string> seen;
        noRepeat(p, target, seen);
      }
    }
    return result;
  }
};
} // namespace cert
#ifndef CERT_LIBRARY
int main(int argc, char **argv) try {
  using namespace cert;
  check(argc == 3, "check-dag FEN file");
  std::ifstream in(argv[2]);
  check(bool(in), "file");
  std::istringstream fen(argv[1]);
  std::string s;
  int clock;
  check(bool(fen >> s >> s >> s >> s >> clock), "clock");
  Position p = parse(argv[1]);
  Replay r{in};
  auto stats = r.verify(p, clock);
  std::cout << (p.side ? "win" : "loss") << ',' << stats.size << ','
            << r.states.size() << ',' << r.choices << ',' << stats.height << ','
            << r.maxQuiet << '\n';
} catch (std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
#endif
