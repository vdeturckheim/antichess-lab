// Independently solve NBBKvK with White as prover. No five-piece input,
// existing move tables or CUDA code. Distances in W are measured in plies.
// B includes the preceding White ply. Zero means no White win.
#include "../../src/fen.hpp"
#include <algorithm>
#include <bit>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>
namespace span {
using U = uint64_t;
using Layer = std::vector<uint8_t>;
constexpr int tableSize = 2 * 65 * 65 * 65 * 65;
constexpr int pairs = 2016;
constexpr int triangle[10] = {0, 1, 2, 3, 9, 10, 11, 18, 19, 27};
struct Pair {
  int a, b;
};
Pair pairOf[pairs];
int pairIndex[64][64], fold[64][65], bucket[64];
U knight[64], bishop[64], king[64], through[64][65];
std::vector<int16_t> raw[3]; // 0 NBK, 1 BBK, 2 NBB, all vs K
U bit(int s) { return U(1) << s; }
int pop(U &m) {
  int i = std::countr_zero(m);
  m &= m - 1;
  return i;
}
int table(int material, int a, int b, int c, int z, int side) {
  return raw[material][side + 2 * (a + 65 * (z + 65 * (b + 65 * c)))];
}
void init(const std::string &dir) {
  const char *names[] = {"NBKvK", "BBKvK", "NBBvK"};
  for (int i = 0; i < 3; ++i) {
    std::ifstream f(dir + "/" + names[i] + ".i16", std::ios::binary);
    auto &t = raw[i];
    t.resize(tableSize);
    if (!f.read(reinterpret_cast<char *>(t.data()), tableSize * 2) ||
        f.peek() != EOF)
      throw std::runtime_error("bad Atlas input");
  }
  int next = 0;
  for (int a = 0; a < 64; ++a) {
    for (int b = 0; b < a; ++b) {
      pairOf[next] = {b, a};
      pairIndex[a][b] = pairIndex[b][a] = next++;
    }
    int f = a % 8, r = a / 8;
    if (f > 3)
      f = 7 - f;
    if (r > 3)
      r = 7 - r;
    bucket[a] = std::max(f, r) + std::min(f, r) * (7 - std::min(f, r)) / 2;
    fold[a][64] = 64;
    for (int b = 0; b < 64; ++b) {
      int x = b % 8, y = b / 8;
      if (a % 8 > 3)
        x = 7 - x;
      if (a / 8 > 3)
        y = 7 - y;
      if (r > f)
        std::swap(x, y);
      fold[a][b] = x + 8 * y;
      int dx = b % 8 - a % 8, dy = b / 8 - a / 8;
      if (a == b)
        continue;
      if (std::abs(dx * dy) == 2)
        knight[a] |= bit(b);
      if (std::max(std::abs(dx), std::abs(dy)) == 1)
        king[a] |= bit(b);
      if (std::abs(dx) == std::abs(dy)) {
        bishop[a] |= bit(b);
        int u = dx > 0 ? 1 : -1, v = dy > 0 ? 1 : -1;
        for (x = b % 8, y = b / 8; unsigned(x) < 8 && unsigned(y) < 8;
             x += u, y += v)
          through[a][b] |= bit(x + 8 * y);
      }
    }
  }
}
template <bool five> struct Board {
  int n, b, c, k, z;
  static constexpr int choices = five ? pairs : 64;
  static constexpr int size = 10 * choices * 4096;
  explicit Board(int key)
      : n(key & 63), c(64), k((key >> 6) & 63),
        z(triangle[(key >> 12) / choices]) {
    int x = (key >> 12) % choices;
    if constexpr (five) {
      b = pairOf[x].a;
      c = pairOf[x].b;
    } else
      b = x;
  }
  U pieces() const { return bit(n) | bit(b) | bit(k) | (five ? bit(c) : 0); }
  bool valid() const {
    return std::popcount(pieces() | bit(z)) == (five ? 5 : 4);
  }
  static int index(int n, int b, int c, int k, int z) {
    auto *m = fold[z];
    int pair = five ? pairIndex[m[b]][m[c]] : m[b];
    return ((bucket[z] * choices + pair) << 12) | (m[k] << 6) | m[n];
  }
  int weight() const { return z % 8 == z / 8 ? 4 : 8; }
  int capture(U targets, const Layer &fresh, bool clock) const {
    if constexpr (!five) {
      // At most three men after capture, so the unclocked Black-turn
      // rank at a mandatory capture already gives the exact value.
      return std::max(0, -table(0, n, b, k, z, 1));
    }
    int d = 0;
    if (targets & bit(n)) {
      int v = table(1, b, c, k, n, 0);
      if (v <= 0)
        return 0;
      d = v + 1;
    }
    if (targets & bit(k)) {
      int v = table(2, n, b, c, k, 0);
      if (v <= 0)
        return 0;
      d = std::max(d, v + 1);
    }
    for (int t : {b, c})
      if (targets & bit(t)) {
        int other = b + c - t;
        int v = clock ? int(fresh[Board<false>::index(n, other, 64, k, t)])
                      : table(0, n, other, k, t, 0) - 1;
        if (v <= 0)
          return 0;
        d = std::max(d, v + 2);
      }
    return d;
  }
  int black(const Layer &previous, const Layer &fresh, bool clock) const {
    U targets = king[z];
    if (targets & pieces())
      return capture(targets, fresh, clock);
    if (previous.empty())
      return 0;
    int worst = 0;
    while (targets) {
      int v = previous[index(n, b, c, k, pop(targets))];
      if (!v)
        return 0;
      worst = std::max(worst, v + 2);
    }
    return worst;
  }
  int white(int key, const Layer &black) const {
    U m = pieces();
    U first = bishop[b] & ~(through[b][n] | through[b][k] | through[b][c]);
    U second =
        five ? bishop[c] & ~(through[c][n] | through[c][k] | through[c][b]) : 0;
    if (bit(z) & (first | second | knight[n] | king[k]))
      return 0;
    int best = 255;
    auto take = [&](int id) {
      int v = black[id];
      if (v)
        best = std::min(best, v);
    };
    U t = knight[n] & ~m;
    while (t)
      take((key ^ n) | pop(t));
    t = king[k] & ~m;
    while (t)
      take((key ^ (k << 6)) | (pop(t) << 6));
    int base = key - ((five ? pairIndex[b][c] : b) << 12);
    t = first & ~m;
    while (t) {
      int s = pop(t);
      take(base + ((five ? pairIndex[s][c] : s) << 12));
    }
    t = second & ~m;
    while (t)
      take(base + (pairIndex[b][pop(t)] << 12));
    return best == 255 ? 0 : best;
  }
};
struct Stats {
  U wins = 0, peakCount = 0;
  int peak = 0, key = -1;
  void add(int id, int d, U weight) {
    if (!d)
      return;
    wins += weight;
    if (d > peak) {
      peak = d;
      peakCount = 0;
      key = id;
    }
    if (d == peak) {
      peakCount += weight;
      if (id < key)
        key = id;
    }
  }
  void merge(const Stats &rhs) {
    if (rhs.peak > peak) {
      peak = rhs.peak;
      peakCount = 0;
      key = rhs.key;
    }
    wins += rhs.wins;
    if (rhs.peak == peak) {
      peakCount += rhs.peakCount;
      key = std::min(key, rhs.key);
    }
  }
};
Layer four[51], full[51];
template <bool five> int solve(Layer *history, std::ostream &out) {
  using P = Board<five>;
  Layer replies(P::size);
  Stats w, b;
  for (int i = 1; i <= 50; ++i) {
    w = {};
    b = {};
    auto &now = history[i];
    now.resize(P::size);
#pragma omp parallel
    {
      Stats x, y;
#pragma omp for schedule(dynamic, 16384)
      for (int id = 0; id < P::size; ++id) {
        P p(id);
        if (!p.valid())
          continue;
        if (i == 1 || !(king[p.z] & p.pieces()))
          replies[id] = p.black(history[i - 1], four[50], true);
        int r = replies[id];
        if (r)
          y.add(id, r - 1, p.weight());
      }
#pragma omp for schedule(dynamic, 16384)
      for (int id = 0; id < P::size; ++id) {
        P p(id);
        if (!p.valid())
          continue;
        int r = p.white(id, replies);
        now[id] = r;
        if (r)
          x.add(id, r, p.weight());
      }
#pragma omp critical
      {
        w.merge(x);
        b.merge(y);
      }
    }
    for (int side = 0; side < 2; ++side) {
      auto &a = side ? b : w;
      out << (five ? "NBBKvK" : "NBKvK") << "," << i << ","
          << (side ? "b" : "w") << "," << a.wins << "," << a.peak << ","
          << a.peakCount << "\n";
    }
  }
  if constexpr (five) {
    if (w.wins != 178326824 || b.wins != 63794016 || w.peak != 144 ||
        b.peak != 143)
      throw std::runtime_error("fresh census mismatch " +
                               std::to_string(w.wins) + " " +
                               std::to_string(b.wins));
  } else if (w.wins != 4828044 || b.wins != 1533452)
    throw std::runtime_error("four-man mismatch " + std::to_string(w.wins) +
                             " " + std::to_string(b.wins));
  return w.key;
}
using Position = anti::Position;
Position decode(int id) {
  Board<true> x(id);
  Position p{};
  p.squares[x.n] = anti::Knight;
  p.squares[x.b] = p.squares[x.c] = anti::Bishop;
  p.squares[x.k] = anti::King;
  p.squares[x.z] = anti::King | 8;
  return p;
}
std::string fen(const Position &p, int h, int ply) {
  std::string s;
  for (int r = 7; r >= 0; --r) {
    int empty = 0;
    for (int f = 0; f < 8; ++f) {
      auto pc = p.squares[8 * r + f];
      if (!pc) {
        ++empty;
        continue;
      }
      if (empty)
        s += char('0' + empty);
      empty = 0;
      s += " PNBRQK  pnbrqk"[pc];
    }
    if (empty)
      s += char('0' + empty);
    if (r)
      s += '/';
  }
  return s + (p.side ? " b - - " : " w - - ") + std::to_string(h) + " " +
         std::to_string(1 + ply / 2);
}
void diagrams(std::ostream &out) {
  out << "fen,orbit\n";
  int total = 0;
  for (int id = 0; id < Board<true>::size; ++id)
    if (full[50][id] == 144) {
      Board<true> x(id);
      int weight = x.weight();
      if (weight == 4) {
        auto t = [](int a) { return a / 8 + 8 * (a % 8); };
        int mirror = Board<true>::index(t(x.n), t(x.b), t(x.c), t(x.k), x.z);
        if (full[50][mirror] != 144)
          throw std::runtime_error("asymmetric rank");
        if (id > mirror)
          continue;
        if (id < mirror)
          weight = 8;
      }
      total += weight;
      out << fen(decode(id), 0, 0) << "," << weight << "\n";
    }
  if (total != 200)
    throw std::runtime_error("peak count");
}
struct Pieces {
  int n = 64, b = 64, c = 64, k = 64, z = 64;
  explicit Pieces(const Position &p) {
    for (int i = 0; i < 64; ++i) {
      if (p.squares[i] == anti::Knight)
        n = i;
      if (p.squares[i] == anti::Bishop)
        (b == 64 ? b : c) = i;
      if (p.squares[i] == anti::King)
        k = i;
      if (p.squares[i] == (anti::King | 8))
        z = i;
    }
  }
  int key() const { return Board<true>::index(n, b, c, k, z); }
};
template <bool five> int distance(int id, int h, int side) {
  Layer *layers = five ? full : four;
  int r = (100 - h + side) / 2;
  if (!r)
    return -1;
  int d = side ? Board<five>(id).black(layers[r - 1], four[50], true)
               : layers[r][id];
  return d ? d - side : -1;
}
// Actual plies to a White win. A capture leading to three or fewer pieces
// has at most 47 remaining plies, so Atlas 2 cutoffs then suffice.
int score(const Position &p, int h, int material) {
  auto [n, b, c, k, z] = Pieces(p);
  if (z == 64)
    return -1;
  if (material < 0)
    return distance<true>(Pieces(p).key(), h, p.side);
  if (!material && n != 64 && b != 64 && k != 64)
    return distance<false>(Board<false>::index(n, b, 64, k, z), h, p.side);
  int v = material == 0   ? table(0, n, b, k, z, p.side)
          : material == 1 ? table(1, b, c, k, z, p.side)
                          : table(2, n, b, c, z, p.side);
  if (p.side)
    v = -v;
  return v > 0 ? v - 1 : -1;
}
void trace(Position p, int d, std::ostream &out) {
  int h = 0, material = -1;
  auto sq = [](int t) {
    return std::string{char('a' + t % 8), char('1' + t / 8)};
  };
  out << "fen,plies_left,legal_moves,distance_optimal_moves,move,capture\n";
  for (int ply = 0; d > 0; ++ply, --d) {
    if (score(p, h, material) != d)
      throw std::runtime_error("trace mismatch");
    auto moves = anti::legal(p);
    int choices = 0, slot = -1, next = material;
    for (int j = 0; j < moves.count; ++j) {
      auto m = moves.items[j];
      int victim = p.squares[m.to], mat = material;
      if (victim && mat < 0)
        mat = victim == anti::Knight ? 1 : victim == anti::King ? 2 : 0;
      int v = !victim && h == 99
                  ? -1
                  : score(anti::play(p, m), victim ? 0 : h + 1, mat);
      if ((p.side && (v < 0 || v >= d)) || (!p.side && v >= 0 && v < d - 1))
        throw std::runtime_error("better alternative");
      if (v == d - 1) {
        if (slot < 0) {
          slot = j;
          next = mat;
        }
        ++choices;
      }
    }
    if (slot < 0)
      throw std::runtime_error("no continuation");
    auto m = moves.items[slot];
    out << fen(p, h, ply) << "," << d << "," << moves.count << "," << choices
        << "," << sq(m.from) << sq(m.to) << "," << int(p.squares[m.to] != 0)
        << "\n";
    h = p.squares[m.to] ? 0 : h + 1;
    material = next;
    p = anti::play(p, m);
  }
  if (p.side || anti::legal(p).count || score(p, h, material) != 0)
    throw std::runtime_error("invalid ending");
}
void unclocked(const Position &p) {
  // Any win in 110 plies must have the first capture by ply 104.
  // Black then needs at least six more plies to take three White pieces.
  // 104 + 148 fits the byte rank, even on nonoptimal paths.
  using P = Board<true>;
  Layer replies(P::size), prev, cur(P::size);
  for (int r = 1; r <= 52; ++r) {
#pragma omp parallel for schedule(dynamic, 16384)
    for (int id = 0; id < P::size; ++id) {
      P x(id);
      if (x.valid() && (r == 1 || !(king[x.z] & x.pieces())))
        replies[id] = x.black(prev, {}, false);
    }
#pragma omp parallel for schedule(dynamic, 16384)
    for (int id = 0; id < P::size; ++id) {
      P x(id);
      if (x.valid())
        cur[id] = x.white(id, replies);
    }
    if (prev.empty())
      prev.resize(P::size);
    cur.swap(prev);
  }
  if (prev[Pieces(p).key()] != 110)
    throw std::runtime_error("expected 110 unclocked");
  std::cerr << "verified unclocked delay example in 110 plies\n";
}
} // namespace span
int main(int argc, char **argv) try {
  using namespace span;
  if (argc != 3 && !(argc == 4 && std::string(argv[3]) == "--delay"))
    throw std::runtime_error("usage: longest RAW_DIR OUTPUT_DIR [--delay]");
  init(argv[1]);
  std::cout
      << "material,black_turns,turn,white_wins,max_dtm,positions_at_max\n";
  solve<false>(four, std::cout);
  auto key = solve<true>(full, std::cout);
  const std::string dir = argv[2];
  auto file = [&](std::string name) {
    std::ofstream out;
    out.exceptions(std::ios::badbit | std::ios::failbit);
    out.open(dir + "/" + name + ".csv");
    return out;
  };
  auto all = file("longest-positions"), line = file("longest-line"),
       shorter = file("delay-line");
  diagrams(all);
  trace(decode(key), 144, line);
  auto delayed = anti::parse("4B3/8/6K1/8/8/4B3/8/1k5N w - - 0 1");
  trace(delayed, 140, shorter);
  if (argc == 4) {
    for (auto &v : full)
      Layer{}.swap(v);
    unclocked(delayed);
  }
} catch (const std::exception &e) {
  std::cerr << e.what() << "\n";
  return 1;
}
