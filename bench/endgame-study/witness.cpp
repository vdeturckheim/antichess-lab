// CPU-only RQKvK countercheck. No CUDA, board bit masks or clock-DP layers.
// Recursing along DTM-optimal winner moves and arbitrary loser moves
// is acyclic, since every such edge reduces the unclocked rank.
#include "../../src/antichess.hpp"
#include <algorithm>
#include <array>
#include <cstdlib>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <string>
#include <unordered_map>
#include <vector>

using namespace anti;
using Rank = int16_t;
constexpr int N = 2 * 65 * 65 * 65 * 65;
constexpr int men[4] = {Rook, King | 8, Queen, King};
struct Range {
  uint8_t best = 255, worst = 255;
};
std::vector<Rank> raw(N);
std::vector<Range> memo(N);
std::unordered_map<uint64_t, bool> verdict;
Position board(int id) {
  Position p{};
  p.side = id % 2;
  id /= 2;
  for (int piece : men) {
    int sq = id % 65;
    if (sq == 64 || p.squares[sq])
      throw std::runtime_error("non-full rank");
    p.squares[sq] = piece;
    id /= 65;
  }
  return p;
}
int encode(const Position &p) {
  int id = p.side;
  int factor = 2;
  for (int pc : men) {
    auto sq = std::find(p.squares, p.squares + 64, pc) - p.squares;
    id += factor * sq;
    factor *= 65;
  }
  return id;
}
std::string square(int i) { return {char('a' + i % 8), char('1' + i / 8)}; }
std::string uci(Move m) { return square(m.from) + square(m.to); }
std::string fen(Position p, int h) {
  std::string s;
  for (int r = 7; r >= 0; --r) {
    int n = 0;
    for (int f = 0; f < 8; ++f) {
      auto pc = p.squares[r * 8 + f];
      if (!pc) {
        ++n;
        continue;
      }
      if (n)
        s += char('0' + n);
      n = 0;
      s += " PNBRQK  pnbrqk"[pc];
    }
    if (n)
      s += char('0' + n);
    if (r)
      s += '/';
  }
  return s + (p.side ? " b" : " w") + " - - " + std::to_string(h) + " 1";
}
int d(int id) { return std::abs(raw[id]) - 1; }
Range bounds(int id) {
  if (memo[id].best != 255)
    return memo[id];
  Position p = board(id);
  auto m = legal(p);
  if (!m.count || p.squares[m.items[0].to])
    return memo[id] = {0, 0};
  int lo = raw[id] > 0 ? 255 : 0, hi = 0;
  for (int k = 0; k < m.count; ++k) {
    int next = encode(play(p, m.items[k]));
    if (raw[id] > 0 && raw[next] != 1 - raw[id])
      continue;
    if (raw[next] * raw[id] >= 0 || d(next) >= d(id))
      throw std::runtime_error("nondecreasing DTM");
    auto child = bounds(next);
    lo = raw[id] > 0 ? std::min(lo, int(child.best))
                     : std::max(lo, int(child.best));
    hi = std::max(hi, int(child.worst));
  }
  if (lo > hi || hi >= d(id))
    throw std::runtime_error("invalid bound");
  return memo[id] = {uint8_t(lo + 1), uint8_t(hi + 1)};
}
// Can the original winner ensure termination within 'left' plies?
// First try an unrestricted-clock certificate. A locally fastest policy
// with enough slack makes further search unnecessary. Otherwise recurse
// with one fewer quiet ply, allowing the winner to change the plan.
bool feasible(int id, int h, int left) {
  if (!raw[id] || left < d(id))
    return false;
  if (h + d(id) < 100 || h + bounds(id).best < 100)
    return true;
  if (h >= 99)
    return false;
  uint64_t key = uint64_t(id) * 65536 + (h * 256 + left);
  if (auto i = verdict.find(key); i != verdict.end())
    return i->second;
  auto p = board(id);
  auto m = legal(p);
  bool winner = raw[id] > 0;
  bool result = !winner;
  for (int j = 0; j < m.count; ++j) {
    int next = encode(play(p, m.items[j]));
    if (winner && raw[next] >= 0)
      continue;
    if (feasible(next, h + 1, left - 1) == winner) {
      result = winner;
      break;
    }
  }
  return verdict[key] = result;
}
struct Step {
  int id, h, left;
  Move action;
};
// Combine a counterstrategy to locally fastest play with a proof that
// meets the original deadline. Stop at the first unavoidable deviation.
std::vector<Step> trace(int id) {
  std::vector<Step> path;
  int t = d(id);
  for (int h = 0; h < 99; ++h, --t) {
    auto p = board(id);
    auto m = legal(p);
    int candidate = -1, dest = -1;
    for (int j = 0; j < m.count; ++j) {
      int next = encode(play(p, m.items[j]));
      if (raw[id] > 0) {
        if (raw[next] >= 0 || !feasible(next, h + 1, t - 1))
          continue;
        candidate = j;
        dest = next;
        if (d(next) + 1 == d(id))
          break;
      } else if (bounds(next).best + h + 1 >= 100) {
        candidate = j;
        dest = next;
        break;
      }
    }
    if (candidate < 0)
      throw std::runtime_error("broken witness");
    path.push_back({id, h, t, m.items[candidate]});
    if (raw[id] > 0 && d(dest) + 1 > d(id))
      return path;
    id = dest;
  }
  throw std::runtime_error("missing departure");
}
// At most (99-h) quiet moves, one capture, then at most 47 plies.
std::string afterMove(int id, int h) {
  int lo = d(id), hi = 99 - h + 1 + 47;
  if (!feasible(id, h, hi))
    return "draw";
  while (lo < hi) {
    int m = (lo + hi) / 2;
    if (feasible(id, h, m))
      hi = m;
    else
      lo = m + 1;
  }
  return std::to_string(1 + lo);
}
int main(int argc, char **argv) try {
  if (argc != 2)
    throw std::runtime_error("witness RQKvK.i16");
  std::ifstream f(argv[1], std::ios::binary);
  if (!f.read(reinterpret_cast<char *>(raw.data()), N * sizeof(Rank)) ||
      f.peek() != EOF)
    throw std::runtime_error("wrong rank size");
  int must[2] = {}, tie[2] = {};
  std::vector<Step> example;
  for (int id = 0; id < N; ++id) {
    if (d(id) < 100)
      continue; // Every subset has DTM below 100.
    auto q = bounds(id);
    if (q.best >= 100) {
      if (!feasible(id, 0, d(id)))
        throw std::runtime_error("cannot meet unclocked deadline");
      ++must[id % 2];
      if (raw[id] > 0) {
        auto path = trace(id);
        if (example.empty() || path.size() < example.size())
          example = path;
      }
    } else if (q.worst >= 100)
      ++tie[id % 2];
  }
  std::cerr << "must_deviate_white=" << must[0]
            << " must_deviate_black=" << must[1] << " tie_white=" << tie[0]
            << " tie_black=" << tie[1] << "\n";
  if (must[0] != 3016 || must[1] != 616 || tie[0] != 968 || tie[1] != 96)
    return 1;
  std::cout << "fen,dtm,remaining_deadline,best_quiet,worst_quiet,move,move_"
               "dtm,meets_deadline,clocked_move_dtm\n";
  for (auto &step : example) {
    auto p = board(step.id);
    auto m = legal(p);
    for (int i = 0; i < m.count; ++i) {
      Move action = m.items[i];
      if (&step != &example.back() && uci(action) != uci(step.action))
        continue;
      int next = encode(play(p, action));
      if (raw[next] * raw[step.id] >= 0)
        continue;
      auto q = bounds(step.id);
      std::cout << fen(p, step.h) << "," << d(step.id) << "," << step.left
                << "," << int(q.best) << "," << int(q.worst) << ","
                << uci(action) << "," << 1 + d(next) << ","
                << feasible(next, step.h + 1, step.left - 1) << ","
                << afterMove(next, step.h + 1) << "\n";
    }
  }
} catch (const std::exception &e) {
  std::cerr << e.what() << "\n";
  return 1;
}
