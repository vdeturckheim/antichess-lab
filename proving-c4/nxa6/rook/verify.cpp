// Standalone Black verifier from antichess-lab src/antichess.hpp, src/fen.hpp and bench/hard-search/check-dag.cpp.
#include <cstdint>

#ifdef __CUDACC__
#define HD __host__ __device__
#else
#define HD
#endif

namespace anti {
enum Piece : uint8_t { Empty, Pawn, Knight, Bishop, Rook, Queen, King };
struct Position {
    uint8_t squares[64]{};
    uint8_t side = 0;
    int8_t ep = -1;
};
struct Move {
    uint8_t from, to, promotion;
};
constexpr int MaxMoves = 512;
struct Moves {
    Move items[MaxMoves];
    int count = 0;
};
HD inline int color(uint8_t piece) { return (piece >> 3) & 1; }
HD inline int kind(uint8_t piece) { return piece & 7; }
HD inline bool inside(int x, int y) { return x >= 0 && x < 8 && y >= 0 && y < 8; }
HD inline void append(Moves& list, int from, int to, bool promote) {
    if (promote) {
        for (int p = Knight; p <= King; ++p)
            list.items[list.count++] = {uint8_t(from), uint8_t(to), uint8_t(p)};
    } else list.items[list.count++] = {uint8_t(from), uint8_t(to), 0};
}
HD inline Moves legal(const Position& pos) {
    Moves captures{}, quiet{};
    constexpr int dx[] = {1, 1, 0, -1, -1, -1, 0, 1};
    constexpr int dy[] = {0, 1, 1, 1, 0, -1, -1, -1};
    constexpr int nx[] = {1, 2, 2, 1, -1, -2, -2, -1};
    constexpr int ny[] = {2, 1, -1, -2, -2, -1, 1, 2};
    for (int from = 0; from < 64; ++from) {
        auto piece = pos.squares[from];
        if (!piece || color(piece) != pos.side) continue;
        int x = from % 8, y = from / 8, type = kind(piece);
        if (type == Pawn) {
            int step = pos.side ? -1 : 1, rank = y + step;
            if (!inside(x, rank)) continue;
            bool promote = rank == 0 || rank == 7;
            for (int offset = -1; offset <= 1; offset += 2) {
                if (!inside(x + offset, rank)) continue;
                int to = rank * 8 + x + offset;
                auto target = pos.squares[to];
                if ((target && color(target) != pos.side) ||
                    (to == pos.ep && !target && pos.squares[to - step * 8] == (Pawn | ((1 - pos.side) << 3))))
                    append(captures, from, to, promote);
            }
            int to = rank * 8 + x;
            if (!pos.squares[to]) {
                append(quiet, from, to, promote);
                if (y == (pos.side ? 6 : 1) && !pos.squares[to + step * 8])
                    append(quiet, from, to + step * 8, false);
            }
            continue;
        }
        for (int d = 0; d < 8; ++d) {
            if (type == Bishop && d % 2 == 0) continue;
            if (type == Rook && d % 2 != 0) continue;
            int sx = type == Knight ? nx[d] : dx[d];
            int sy = type == Knight ? ny[d] : dy[d];
            int limit = (type == King || type == Knight) ? 1 : 7;
            for (int distance = 1; distance <= limit; ++distance) {
                int tx = x + sx * distance, ty = y + sy * distance;
                if (!inside(tx, ty)) break;
                int to = ty * 8 + tx;
                auto target = pos.squares[to];
                if (target) {
                    if (color(target) != pos.side) append(captures, from, to, false);
                    break;
                }
                append(quiet, from, to, false);
            }
        }
    }
    return captures.count ? captures : quiet;
}
HD inline Position play(Position pos, Move move) {
    auto piece = pos.squares[move.from];
    int step = pos.side ? -8 : 8;
    if (kind(piece) == Pawn && move.to == pos.ep && !pos.squares[move.to])
        pos.squares[move.to - step] = Empty;
    pos.ep = -1;
    if (kind(piece) == Pawn && int(move.to) - int(move.from) == 2 * step)
        pos.ep = move.from + step;
    pos.squares[move.from] = Empty;
    pos.squares[move.to] = move.promotion ? uint8_t(move.promotion | (pos.side << 3)) : piece;
    pos.side ^= 1;
    return pos;
}
}
#include <cctype>
#include <sstream>
#include <stdexcept>
namespace anti {
inline Position parse(const std::string &fen) {
  std::istringstream input(fen);
  std::string board, side, castling, ep;
  if (!(input >> board >> side >> castling >> ep))
    throw std::runtime_error("invalid FEN");
  Position p;
  int rank = 7, file = 0;
  const std::string pieces = " PNBRQK";
  for (char c : board) {
    if (c == '/') {
      if (file != 8 || rank == 0)
        throw std::runtime_error("invalid rank");
      --rank;
      file = 0;
      continue;
    }
    if (c >= '1' && c <= '8') {
      file += c - '0';
      continue;
    }
    auto type = pieces.find(char(std::toupper(c)));
    if (type == std::string::npos || !type || file >= 8)
      throw std::runtime_error("invalid piece");
    p.squares[rank * 8 + file++] = uint8_t(type | (std::islower(c) ? 8 : 0));
  }
  if (rank != 0 || file != 8 || (side != "w" && side != "b"))
    throw std::runtime_error("invalid FEN");
  p.side = side == "b";
  if (ep != "-") {
    if (ep.size() != 2 || ep[0] < 'a' || ep[0] > 'h' ||
        ep[1] != (p.side ? '3' : '6'))
      throw std::runtime_error("invalid en passant");
    p.ep = (ep[1] - '1') * 8 + ep[0] - 'a';
    if (p.squares[p.ep] ||
        p.squares[p.ep + (p.side ? 8 : -8)] != (Pawn | ((1 - p.side) << 3)))
      throw std::runtime_error("missing en passant pawn");
  }
  return p;
}
} // namespace anti
// Independent array-based verifier for depth-first Black strategy streams.
// Reads UCI choices only. No search graph, hashes or child links supplied.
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
struct Stats {
  uint64_t size = 0;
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
      check(child.size <= std::numeric_limits<uint64_t>::max() - result.size,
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
int main(int argc, char **argv) try {
  using namespace cert;
  check(argc == 1, "usage: run verify in the rook directory");
  auto p = parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1");
  std::istringstream line("c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5a2 a1a2 f8c5 "
                          "c2h7 c5f2 h7g7 f2e1 g7h8 e1d2 h8g8 d2c1 g8e8 c1b2 a2b2 a7a5 e8e6 f7e6 e2e4 a5a4 "
                          "b2b3 a4b3 b5b6 c7b6 f1a6 b8a6");
  int clock = 0;
  for (std::string u; line >> u;) {
    auto moves = legal(p);
    int j = 0;
    while (j < moves.count && code(moves.items[j]) != u)
      ++j;
    check(j < moves.count, "illegal prefix");
    auto m = moves.items[j];
    clock = zero(p, m) ? 0 : clock + 1;
    p = play(p, m);
  }
  auto replies = legal(p);
  check(clock == 0 && replies.count == 8 && identity(p) == identity(parse(
       "r1b5/8/np2p3/8/4P3/1p6/6PP/6NR w - - 0 18")), "prefix");
  std::cout << "white_18,white_19,black_19,result,expanded,states,choices,max_plies,max_quiet_plies\n";
  int branches = 0;
  for (int i = 0; i < replies.count; ++i) {
    auto m = replies.items[i];
    auto u = code(m);
    if (u != "g1e2" && u != "g1h3")
      continue;
    ++branches;
    auto q = play(p, m);
    auto defenders = legal(q);
    int j = 0;
    while (j < defenders.count && code(defenders.items[j]) != "b3b2")
      ++j;
    check(j < defenders.count && zero(q, defenders.items[j]), "illegal b2");
    auto r = play(q, defenders.items[j]);
    auto moves = legal(r);
    check(moves.count == (u == "g1e2" ? 18 : 14), "wrong number of replies");
    for (int k = 0; k < moves.count; ++k) {
      auto n = moves.items[k];
      auto v = code(n);
      std::cout << u << ',' << v << ',';
      if (u == "g1e2" && (v == "h1a1" || v == "h1c1")) {
        std::cout << ",unknown,,,,,\n";
        continue;
      }
      auto name = u + "-" + v + ".dag";
      std::ifstream in(name);
      if (!in) throw std::runtime_error("missing " + name);
      Replay replay{in};
      auto stats = replay.verify(play(r, n), zero(r, n) ? 0 : 1);
      std::cout << code(stats.choice) << ",black-win," << stats.size << ','
                << replay.states.size() << ',' << replay.choices << ','
                << stats.height << ',' << replay.maxQuiet << '\n';
    }
  }
  check(branches == 2, "missing knight choice");
} catch (std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
