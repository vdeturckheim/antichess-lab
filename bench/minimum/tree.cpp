// Certify a lower bound on the number of nodes in an expanded strategy.
#include "../../src/board.hpp"
#include "../../src/fen.hpp"
#include <algorithm>
#include <chrono>
#include <cstring>
#include <iostream>
#include <memory>
using namespace anti;
constexpr int fail = 100000;
struct Entry {
  Board board{};
  unsigned failed = 0;
};
constexpr size_t slots = 1u << 23;
std::unique_ptr<Entry[]> cache;
uint64_t calls, hits;
int attack(const Board &, int);
int defend(const Board &b, int budget) {
  ++calls;
  MoveBuffer<MaxMoves> l;
  expand(b, tables, l);
  if (l.count < 0)
    return 1;
  if (!l.count || budget <= l.count)
    return fail;
  if (l.count > MaxMoves)
    throw std::runtime_error("move overflow");
  int sum = 1;
  // A nonterminal attack consumes at least three nodes, even if the
  // defender has just one forced move into an immediate terminal.
  int reserve = 0;
  if (l.count > 1) {
    for (int j = 0; j < l.count; j++) {
      auto c = b.after(l.moves[j]);
      MoveBuffer<1> moves;
      expand(c, tables, moves);
      if (moves.count < 0)
        return fail;
      reserve += moves.count ? 3 : 1;
      if (1 + reserve > budget)
        return fail;
    }
  }
  for (int j = 0; j < l.count; j++) {
    auto c = b.after(l.moves[j]);
    if (l.count > 1) {
      MoveBuffer<1> moves;
      expand(c, tables, moves);
      reserve -= moves.count ? 3 : 1;
    }
    sum += attack(c, budget - sum - reserve);
    if (sum > budget)
      return fail;
  }
  return sum;
}
int attack(const Board &b, int budget) {
  ++calls;
  if (budget < 1)
    return fail;
  auto h = b.side[0] + b.side[1] * 13904103;
  for (int i = 1; i <= 6; i++)
    h = (h ^ b.pieces[i]) * 0x9e3779b97f4a7c15ULL;
  auto &entry = cache[h >> (64 - 23)];
  if (entry.failed >= unsigned(budget) && !memcmp(&entry.board, &b, sizeof b)) {
    hits++;
    return fail;
  }
  MoveBuffer<MaxMoves> l;
  expand(b, tables, l);
  if (l.count < 0)
    return fail;
  if (l.count == 0)
    return 1;
  if (l.count > MaxMoves)
    throw std::runtime_error("move overflow");
  int best = fail;
  for (int i = 0; i < l.count && budget >= 3; i++) {
    int limit = std::min(budget, best - 1);
    if (limit < 3)
      break;
    int n = defend(b.after(l.moves[i]), limit - 1);
    if (n < fail)
      best = n + 1;
  }
  if (best == fail)
    entry = {b, unsigned(budget)};
  return best;
}
int main(int argc, char **argv) {
  int budget = argc > 1 ? std::stoi(argv[1]) : 24;
  if (budget < 3 || budget > 128)
    return 1;
  cache.reset(new Entry[slots]{});
  std::string s;
  std::getline(std::cin, s);
  Board b(parse(s));
  MoveBuffer<MaxMoves> l;
  expand(b, tables, l);
  auto t = std::chrono::steady_clock::now();
  for (int j = 0; j < l.count; j++) {
    auto m = l.moves[j];
    calls = hits = 0;
    int n = defend(b.after(m), budget - 1);
    std::cout << char('a' + m.from % 8) << char('1' + m.from / 8)
              << char('a' + m.to % 8) << char('1' + m.to / 8) << ","
              << (n < fail ? n + 1 : 0) << "," << calls << "," << hits << ","
              << std::chrono::duration<double>(
                     std::chrono::steady_clock::now() - t)
                     .count()
              << std::endl;
  }
}
