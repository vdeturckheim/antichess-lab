// Independent CPU solver for late-clock five-piece positions. Inputs are only
// the published Atlas 2 four-piece ranks. No CUDA or five-piece data required.
#include "../../src/fen.hpp"
#include <algorithm>
#include <array>
#include <fstream>
#include <iostream>
#include <limits>
#include <unordered_map>
#include <utility>
#include <vector>
using namespace anti;
constexpr int N = 2 * 65 * 65 * 65 * 65;
std::array<std::vector<int16_t>, 4> tables;
int codes[7][7][7]{};
std::unordered_map<uint64_t, int16_t> memo;
struct Entry {
  int table, id;
  int rank() const { return tables[table][id]; }
};
// Three white men and a black king, slots W B W W. Equal white pieces
// are inserted in square order. A capture by White instead ends the game.
Entry index(const Position &p) {
  std::array<std::pair<int, int>, 3> white{};
  int n = 0, black = -1;
  for (int i = 0; i < 64; ++i) {
    int pc = p.squares[i];
    if (!pc)
      continue;
    if (pc == (King | 8))
      black = i;
    else {
      if (n == 3)
        throw std::runtime_error("expected three white pieces");
      white[n++] = {pc, i};
    }
  }
  if (n != 3 || black < 0)
    throw std::runtime_error("outside puzzle material");
  std::sort(white.begin(), white.end());
  int code = codes[white[0].first][white[1].first][white[2].first] - 1;
  if (code < 0)
    throw std::runtime_error("material outside selected puzzle");
  return {code, p.side + 2 * (white[0].second +
                              65 * (black + 65 * (white[1].second +
                                                  65 * white[2].second)))};
}
// Return signed (DTM+1). Inspect only the part of the four-piece graph
// that might exceed the quiet allowance. Use the original DTM as a lower
// bound on every surviving win. The spare-plies parameter decreases even
// when a path revisits a position, so recursive calls are finite.
int four(const Position &p, int spare) {
  Entry e = index(p);
  int r = e.rank();
  if (std::abs(r) <= spare + 1)
    return r;
  uint64_t key = (uint64_t(e.table) * N + e.id) * 100 + spare;
  if (auto it = memo.find(key); it != memo.end())
    return it->second;
  auto moves = legal(p);
  if (!moves.count || p.squares[moves.items[0].to])
    return r;
  if (!spare)
    return 0;
  std::vector<std::pair<int, int>> options;
  for (int i = 0; i < moves.count; ++i) {
    auto q = play(p, moves.items[i]);
    int a = index(q).rank();
    if (r > 0 && a >= 0)
      continue;
    if (r < 0 && a <= 0)
      throw std::runtime_error("loss invariant");
    options.emplace_back(-a, i);
  }
  std::sort(options.begin(), options.end());
  int d = 0;
  for (auto [bound, i] : options) {
    if (r > 0 && d && bound + 1 >= d)
      break;
    int child = four(play(p, moves.items[i]), spare - 1);
    if (r < 0 && !child) {
      d = 0;
      break;
    }
    if (!child)
      continue;
    int v = std::abs(child) + 1;
    if (!d || (r > 0 ? v < d : v > d))
      d = v;
  }
  if (memo.size() > 12000000)
    throw std::runtime_error("memo budget exhausted");
  return memo[key] = r > 0 ? d : -d;
}
int five(const Position &p, int spare);
int child(const Position &p, Move m, int spare) {
  Position next = play(p, m);
  if (p.squares[m.to]) {
    if (p.side == 0)
      return 1; // White took Black's last piece.
    return four(next, 99);
  }
  return spare ? five(next, spare - 1) : 0;
}
int five(const Position &p, int spare) {
  int best = 32767, worst = 0;
  bool draw = false;
  auto moves = legal(p);
  if (!moves.count)
    return 1;
  for (int i = 0; i < moves.count; ++i) {
    int r = child(p, moves.items[i], spare);
    if (r < 0)
      best = std::min(best, -r);
    else if (!r)
      draw = true;
    else
      worst = std::max(worst, r);
  }
  return best < 32767 ? 1 + best : draw ? 0 : -1 - worst;
}
// Independently bracket the unclocked win with depth limits 13 and 14.
// Once a capture occurs the remaining four-man distance is an exact cutoff.
struct Bound {
  int denied = -1, won = 255;
};
std::unordered_map<uint64_t, Bound> win;
bool whiteWithin(const Position &p, int limit) {
  if (limit < 0)
    return false;
  uint64_t id = p.side;
  for (int s = 0; s < 64; ++s)
    if (p.squares[s])
      id = (id << 10) | (p.squares[s] << 6) | s;
  if (win.size() > 12000000)
    throw std::runtime_error("unclocked memo budget exhausted");
  auto &b = win[id];
  if (b.denied >= limit)
    return false;
  if (b.won <= limit)
    return true;
  auto moves = legal(p);
  if (!moves.count)
    return !p.side;
  bool answer = bool(p.side);
  if (!limit)
    answer = false;
  else
    for (int i = 0; i < moves.count; ++i) {
      Move m = moves.items[i];
      Position q = play(p, m);
      bool ok;
      if (p.squares[m.to]) {
        int v = p.side ? index(q).rank() : 0;
        ok = v > 0 && v <= limit;
      } else
        ok = whiteWithin(q, limit - 1);
      if (ok == !p.side) {
        answer = ok;
        break;
      }
    }
  if (answer)
    b.won = std::min(b.won, limit);
  else
    b.denied = std::max(b.denied, limit);
  return answer;
}
std::string move(Move m) {
  auto square = [](int s) {
    return std::string{char('a' + s % 8), char('1' + s / 8)};
  };
  return square(m.from) + square(m.to);
}
void show(const Position &p, int spare, std::string line, int ply) {
  auto moves = legal(p);
  int r = five(p, spare), count = 0;
  for (int i = 0; i < moves.count; ++i) {
    auto m = moves.items[i];
    int z = child(p, m, spare);
    bool chosen = r > 0 ? z == 1 - r : true;
    if (r > 0 && ply && count)
      continue;
    if (!ply || chosen)
      std::cout << line + move(m) << "," << 99 - spare << ","
                << int(p.squares[m.to] != 0) << "," << -z << "\n";
    if (!chosen)
      continue;
    ++count;
    if (!ply && r > 0 && move(m) != (spare == 1 ? "d2b1" : "d3c4"))
      throw std::runtime_error("unexpected solution");
    if (spare && !p.squares[m.to])
      show(play(p, m), spare - 1, line + move(m) + " ", ply + 1);
  }
  if (!ply && count != 1)
    throw std::runtime_error("expected unique move");
}
// Follow every line on which both sides optimize the clocked distance.
// This second check of the maximal-delay examples has no bitboard or
// symmetry code and searches all legal moves at each node.
void optimal(const Position &p, int spare, int value, const std::string &fen,
             std::string line, int winning) {
  auto moves = legal(p);
  std::vector<Move> best;
  int count = 0;
  for (int i = 0; i < moves.count; ++i) {
    Move m = moves.items[i];
    int v = child(p, m, spare);
    count += v < 0;
    if (value == (value > 0 ? 1 - v : -1 - v))
      best.push_back(m);
  }
  if (best.empty())
    throw std::runtime_error("missing optimal move");
  if (line.empty())
    winning = count;
  for (auto m : best) {
    std::string next = line.empty() ? move(m) : line + " " + move(m);
    if (p.squares[m.to]) {
      if (!p.side || p.squares[m.to] != Knight || m.to != 1 || value != -110)
        throw std::runtime_error("unexpected final offer");
      std::cout << fen << "," << winning << "," << next << ",108\n";
    } else {
      if (!spare)
        throw std::runtime_error("late quiet move");
      optimal(play(p, m), spare - 1, value > 0 ? 1 - value : -1 - value, fen,
              next, winning);
    }
  }
}
void extrema() {
  std::cout
      << "fen,winning_first_moves,optimal_line_to_capture,remaining_plies\n";
  std::string row;
  int count = 0;
  std::getline(std::cin, row);
  while (std::getline(std::cin, row)) {
    std::string fen = row.substr(0, row.find(','));
    int h = std::stoi(fen.substr(fen.rfind(" - - ") + 5));
    if (h < 93 || h > 98)
      throw std::runtime_error("unexpected starting clock");
    auto p = parse(fen);
    int r = five(p, 99 - h);
    if (r != std::stoi(row.substr(row.rfind(',') + 1)) + 1)
      throw std::runtime_error("peak replay mismatch");
    optimal(p, 99 - h, r, fen, "", 0);
    ++count;
  }
  if (count != 14)
    throw std::runtime_error("missing peak positions");
}
int main(int argc, char **argv) try {
  bool hundred = argc == 3 && std::string(argv[2]) == "hundred";
  bool peaks = argc == 3 && std::string(argv[2]) == "extrema";
  if (argc != 2 && !hundred && !peaks)
    throw std::runtime_error("puzzle ATLAS_RAW_DIR [hundred|extrema]");
  int slot = 0;
  std::vector<std::string> names =
      (hundred || peaks)
          ? std::vector<std::string>{"NRQvK", "NRKvK", "NQKvK", "RQKvK"}
          : std::vector<std::string>{"BKKvK", "NBKvK", "NKKvK"};
  const std::string letters = " PNBRQK";
  for (const auto &name : names) {
    auto &r = tables[slot++];
    codes[letters.find(name[0])][letters.find(name[1])][letters.find(name[2])] =
        slot;
    r.resize(N);
    std::ifstream f(std::string(argv[1]) + "/" + name + ".i16",
                    std::ios::binary);
    if (!f.read(reinterpret_cast<char *>(r.data()), N * sizeof(int16_t)) ||
        f.peek() != EOF)
      throw std::runtime_error("rank file missing");
  }
  if (peaks) {
    extrema();
    return 0;
  }
  if (hundred) {
    Position pos = parse("5Q2/8/8/8/8/2R5/3N1K2/k7 w - - 98 1");
    if (whiteWithin(pos, 9) || !whiteWithin(pos, 10) || five(pos, 1) != 111)
      throw std::runtime_error("unexpected hundred-ply result");
    int fast = 0;
    auto moves = legal(pos);
    for (int i = 0; i < moves.count; ++i) {
      auto m = moves.items[i];
      if (!pos.squares[m.to] && whiteWithin(play(pos, m), 9)) {
        ++fast;
        if (move(m) != "d2b3")
          throw std::runtime_error("unexpected fastest move");
      }
    }
    if (fast != 1)
      throw std::runtime_error("expected unique shortest move");
    std::cout << "moves,clock_before_last_move,capture,signed_plies_from_last_"
                 "mover\n";
    show(pos, 1, "", 0);
    std::cerr << "cached five-piece unclocked states=" << win.size()
              << " four-piece clock states=" << memo.size() << "\n";
    return 0;
  }
  Position late = parse("8/8/8/8/7B/3K4/6N1/k2K4 w - - 96 1");
  Position fresh = parse("8/6N1/8/8/8/8/5B2/kK1K4 b - - 0 1");
  if (whiteWithin(late, 13) || !whiteWithin(late, 14))
    throw std::runtime_error("unclocked deadline mismatch");
  std::cerr << "cached five-piece unclocked states=" << win.size() << "\n";
  auto forced = legal(fresh);
  if (forced.count != 1 || move(forced.items[0]) != "a1b1" ||
      index(play(fresh, forced.items[0])).rank() != 121)
    throw std::runtime_error("unexpected unclocked capture");
  if (five(late, 3) != 109 || five(fresh, 99) != 0)
    throw std::runtime_error("unexpected minimax result");
  std::cout
      << "moves,clock_before_last_move,capture,signed_plies_from_last_mover\n";
  show(late, 3, "", 0);
  show(fresh, 99, "", 0);
  std::cerr << "cached four-piece clock states=" << memo.size() << "\n";
} catch (const std::exception &e) {
  std::cerr << e.what() << "\n";
  return 1;
}
