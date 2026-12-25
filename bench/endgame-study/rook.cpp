// Independent NKKvRK and RKKvNK White-win solver. First capture can occur on
// either side. Compute exact DTM for every quiet allowance until WDL
// stabilizes.
#include "../../src/fen.hpp"
#include <algorithm>
#include <array>
#include <bit>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>
namespace rook {
using U = uint64_t;
using Row = std::vector<uint16_t>;
constexpr int hidden = 65535;
bool swapSides;
bool resetClock = true;
constexpr int pairs = 2016, size = 10 * pairs * 4096;
constexpr int anchor[] = {0, 1, 2, 3, 9, 10, 11, 18, 19, 27};
struct Duo {
  int a, b;
};
Duo pair[pairs];
int address[64][64], fold[64][64], bucket[64];
U knight[64], king[64], rays[64], tail[64][64];
std::vector<int16_t> atlas[4]; // RKKvK, RKKvN, NKvKK, NKvRK
U bit(int s) { return U(1) << s; }
int pop(U &v) {
  int s = std::countr_zero(v);
  v &= v - 1;
  return s;
}
void init(const std::string &dir) {
  const char *names[] = {swapSides ? "NKKvK" : "RKKvK",
                         swapSides ? "NKKvR" : "RKKvN",
                         swapSides ? "RKvKK" : "NKvKK", "NKvRK"};
  for (int j = 0; j < 4; ++j) {
    auto &v = atlas[j];
    v.resize(2 * 65 * 65 * 65 * 65);
    std::ifstream f(dir + "/" + names[j] + ".i16", std::ios::binary);
    if (!f.read(reinterpret_cast<char *>(v.data()), 2 * v.size()) ||
        f.peek() != EOF)
      throw std::runtime_error("bad Atlas input");
  }
  int k = 0;
  for (int a = 0; a < 64; ++a) {
    for (int b = 0; b < a; ++b) {
      pair[k] = {b, a};
      address[a][b] = address[b][a] = k++;
    }
    int min = 64;
    for (int t = 0; t < 8; ++t) {
      auto map = [t](int s) {
        if (t & 1)
          s ^= 7;
        if (t & 2)
          s ^= 56;
        if (t & 4)
          s = 8 * (s % 8) + s / 8;
        return s;
      };
      if (map(a) >= min)
        continue;
      min = map(a);
      for (int b = 0; b < 64; ++b)
        fold[a][b] = map(b);
    }
    bucket[a] = int(std::find(anchor, anchor + 10, min) - anchor);
    if (bucket[a] >= 10)
      throw std::runtime_error("anchor");
    for (int b = 0; b < 64; ++b)
      if (a != b) {
        int dx = b % 8 - a % 8, dy = b / 8 - a / 8;
        if (std::abs(dx * dy) == 2)
          knight[a] |= bit(b);
        if (std::max(std::abs(dx), std::abs(dy)) == 1)
          king[a] |= bit(b);
        if (dx && dy)
          continue;
        rays[a] |= bit(b);
        int x = b % 8, y = b / 8;
        do {
          tail[a][b] |= bit(8 * y + x);
          x += (dx > 0) - (dx < 0);
          y += (dy > 0) - (dy < 0);
        } while (unsigned(x) < 8 && unsigned(y) < 8);
      }
  }
}
int rank(int material, int a, int b, int c, int d, int side) {
  return atlas[material][side + 2 * (a + 65 * (b + 65 * (c + 65 * d)))];
}
// After White takes Black's rook, the child is NKKvK. Recompute
// after-reset distances using all 50 deadlines for Black's first capture.
constexpr int fourSize = 10 * pairs * 64;
using Byte = std::vector<uint8_t>;
Byte wins[51], reply(fourSize);
int fourId(int n, int a, int b, int k) {
  auto *f = fold[k];
  return ((bucket[k] * pairs + address[f[a]][f[b]]) << 6) | f[n];
}
int fourReply(int n, int a, int b, int k, int i) {
  U adj = king[k];
  if (adj & (bit(n) | bit(a) | bit(b)))
    return std::max(0, -rank(0, n, k, std::min(a, b), std::max(a, b), 1));
  if (i == 1)
    return 0;
  int v = 0;
  while (adj) {
    int r = wins[i - 1][fourId(n, a, b, pop(adj))];
    if (!r)
      return 0;
    v = std::max(v, r + 2);
  }
  return v;
}
void prepare() {
  int hiddenW = 0, hiddenB = 0;
  for (int i = 1; i <= 50; ++i) {
    auto &cur = wins[i];
    cur.resize(fourSize);
#pragma omp parallel for
    for (int u = 0; u < fourSize; ++u) {
      auto [a, b] = pair[(u >> 6) % pairs];
      int n = u & 63, k = anchor[(u >> 6) / pairs];
      if (std::popcount(bit(a) | bit(b) | bit(n) | bit(k)) != 4)
        continue;
      reply[u] = fourReply(n, a, b, k, i);
    }
#pragma omp parallel for
    for (int u = 0; u < fourSize; ++u) {
      auto [a, b] = pair[(u >> 6) % pairs];
      int n = u & 63, k = anchor[(u >> 6) / pairs];
      U occ = bit(a) | bit(b) | bit(n);
      if (std::popcount(occ | bit(k)) != 4)
        continue;
      if ((king[a] | king[b] | knight[n]) & bit(k))
        continue;
      int best = 255;
      auto visit = [&](int v) {
        if (reply[v])
          best = std::min(best, int(reply[v]));
      };
      U m = knight[n] & ~occ;
      while (m)
        visit((u ^ n) | pop(m));
      int base = u - (address[a][b] << 6);
      for (int s : {a, b}) {
        m = king[s] & ~occ;
        while (m)
          visit(base + (address[a + b - s][pop(m)] << 6));
      }
      cur[u] = best == 255 ? 0 : best;
    }
  }
  for (int u = 0; u < fourSize; ++u) {
    auto [a, b] = pair[(u >> 6) % pairs];
    int n = u & 63, k = anchor[(u >> 6) / pairs];
    if (std::popcount(bit(a) | bit(b) | bit(n) | bit(k)) != 4)
      continue;
    int d = rank(0, n, k, a, b, 0), e = -rank(0, n, k, a, b, 1);
    int w = k / 8 == k % 8 ? 4 : 8;
    if (wins[50][u]) {
      if (wins[50][u] + 1 != d)
        throw std::runtime_error("four white");
    } else if (d > 0)
      hiddenW += w;
    if (reply[u]) {
      if (reply[u] != e)
        throw std::runtime_error("four black");
    } else if (e > 0)
      hiddenB += w;
  }
  if (hiddenW != 40 || hiddenB != 64)
    throw std::runtime_error("four reset count");
}
struct State {
  int r, n, k, a, b;
  explicit State(int u)
      : r(u & 63), n((u >> 6) & 63), k(anchor[(u >> 12) / pairs]) {
    auto x = pair[(u >> 12) % pairs];
    a = x.a;
    b = x.b;
  }
  static int code(int r, int n, int k, int a, int b) {
    auto *m = fold[k];
    return ((bucket[k] * pairs + address[m[a]][m[b]]) << 12) | (m[n] << 6) |
           m[r];
  }
  U whites() const { return bit(r) | bit(a) | bit(b); }
  U blacks() const { return bit(n) | bit(k); }
  bool valid() const { return std::popcount(whites() | blacks()) == 5; }
  int weight() const { return (k / 8 == k % 8) ? 4 : 8; }
  U blackStep() const {
    if (!swapSides)
      return knight[n];
    return rays[n] & ~(tail[n][k] | (tail[n][a] & ~bit(a)) |
                       (tail[n][b] & ~bit(b)) | (tail[n][r] & ~bit(r)));
  }
  U slide() const {
    if (swapSides)
      return knight[r];
    return rays[r] & ~(tail[r][a] | tail[r][b] | (tail[r][k] & ~bit(k)) |
                       (tail[r][n] & ~bit(n)));
  }
  bool whiteMust() const { return blacks() & (slide() | king[a] | king[b]); }
  bool blackMust() const { return whites() & (blackStep() | king[k]); }
  int takeWhite() const {
    int best = hidden + 1;
    for (int t : {n, k}) {
      auto check = [&](int x, int y, int z) {
        int d = -rank(t == n ? 0 : 1, x, n + k - t, std::min(y, z),
                      std::max(y, z), 1);
        if (resetClock && swapSides && t == n && d > 100 &&
            !reply[fourId(x, y, z, k)])
          d = hidden;
        if (d > 0)
          best = std::min(best, d);
      };
      if (bit(t) & slide())
        check(t, a, b);
      if (bit(t) & king[a])
        check(r, t, b);
      if (bit(t) & king[b])
        check(r, a, t);
    }
    return best == hidden + 1 ? 0 : best;
  }
  int takeBlack() const {
    int worst = 0;
    for (int i = 0; i < 2; ++i) {
      U targets = (i ? king[k] : blackStep()) & whites();
      while (targets) {
        int t = pop(targets);
        // After the capture exchange colors to use Atlas 2's NKvXX.
        int d = rank(t == r ? 2 : 3, i ? n : t, t == r ? a : r, i ? t : k,
                     t == r ? b : a + b - t, 1);
        if (swapSides && t != r)
          d = rank(3, r, i ? n : t, a + b - t, i ? t : k, 0);
        if (d <= 0)
          return 0;
        worst = std::max(worst, d);
      }
    }
    return worst;
  }
  int white(int u, const Row &prev) const {
    int best = hidden + 1;
    auto visit = [&](int key) {
      int d = prev[key];
      if (d)
        best = std::min(best, d == hidden ? hidden : d + 1);
    };
    U m = slide() & ~whites();
    while (m)
      visit((u ^ r) | pop(m));
    int base = u - (address[a][b] << 12);
    for (int from : {a, b}) {
      m = king[from] & ~whites();
      while (m)
        visit(base + (address[a + b - from][pop(m)] << 12));
    }
    return best == hidden + 1 ? 0 : best;
  }
  int black(int u, const auto &prev) const {
    int worst = 0;
    U m = blackStep() & ~bit(k);
    while (m) {
      int v = prev[(u ^ (n << 6)) | (pop(m) << 6)];
      if (!v)
        return 0;
      worst = std::max(worst, v == hidden ? hidden : v + 1);
    }
    m = king[k] & ~bit(n);
    while (m) {
      int v = prev[code(r, n, pop(m), a, b)];
      if (!v)
        return 0;
      worst = std::max(worst, v == hidden ? hidden : v + 1);
    }
    return worst;
  }
};
struct Stats {
  U direct = 0, count = 0, maxCount = 0, added = 0;
  int peak = 0, id = -1, example = -1;
  void record(int key, int v, int prior, int weight) {
    if (!v)
      return;
    direct += weight;
    if (!prior) {
      added += weight;
      if (example < 0 || key < example)
        example = key;
    }
    if (v == hidden)
      return;
    count += weight;
    if (v > peak) {
      peak = v;
      maxCount = 0;
      id = key;
    }
    if (v == peak) {
      maxCount += weight;
      id = std::min(id, key);
    }
  }
  void merge(const Stats &rhs) {
    direct += rhs.direct;
    count += rhs.count;
    added += rhs.added;
    if (rhs.example >= 0 && (example < 0 || example > rhs.example))
      example = rhs.example;
    if (!rhs.peak)
      return;
    if (rhs.peak > peak) {
      peak = rhs.peak;
      maxCount = 0;
      id = rhs.id;
    }
    if (rhs.peak == peak) {
      maxCount += rhs.maxCount;
      id = std::min(id, rhs.id);
    }
  }
};
std::vector<uint8_t> saved[50]; // White, t=1,3,...,99
int root = -1;
anti::Position board(int key, int side) {
  State s(key);
  anti::Position p{};
  p.squares[s.a] = p.squares[s.b] = anti::King;
  p.squares[s.k] = anti::King | 8;
  p.squares[s.r] = swapSides ? anti::Knight : anti::Rook;
  p.squares[s.n] = (swapSides ? anti::Rook : anti::Knight) | 8;
  p.side = side;
  return p;
}
std::string fen(const anti::Position &p, int h, int ply) {
  std::string f;
  for (int r = 7; r >= 0; --r) {
    int n = 0;
    for (int c = 0; c < 8; ++c) {
      auto v = p.squares[8 * r + c];
      if (!v) {
        ++n;
        continue;
      }
      if (n)
        f += char('0' + n);
      n = 0;
      f += " PNBRQK  pnbrqk"[v];
    }
    if (n)
      f += char('0' + n);
    if (r)
      f += '/';
  }
  return f + (p.side ? " b - - " : " w - - ") + std::to_string(h) + " " +
         std::to_string(1 + ply / 2);
}
int value(const anti::Position &p, int h, int mat) {
  int a = 64, b = 64, r = 64, n = 64, k = 64;
  for (int s = 0; s < 64; ++s) {
    int pc = p.squares[s];
    if (pc == anti::King)
      (a == 64 ? a : b) = s;
    else if (pc == (anti::King | 8))
      k = s;
    else if (pc & 8)
      n = s;
    else if (pc)
      r = s;
  }
  if (k == 64 && n == 64)
    return -1;
  if (a == 64 && r == 64)
    return 0;
  if (mat < 0) {
    int u = State::code(r, n, k, a, b);
    State x(u);
    int d;
    if (!p.side)
      d = saved[(99 - h) / 2][u];
    else if (x.blackMust())
      d = x.takeBlack();
    else
      d = h == 99 ? 0 : x.black(u, saved[(98 - h) / 2]);
    return d && d != hidden ? d : -1;
  }
  if (swapSides && !mat && r != 64 && k != 64 && b != 64) {
    int i = (100 - h + p.side) / 2;
    if (!i)
      return -1;
    int d = p.side ? fourReply(r, a, b, k, i) : wins[i][fourId(r, a, b, k)];
    return d ? d - p.side : -1;
  }
  int v;
  if (mat < 2)
    v = rank(mat, r, mat ? n : k, a, b, p.side);
  else if (mat == 2)
    v = rank(2, n, a, k, b, 1 - p.side);
  else
    v = swapSides ? rank(3, r, n, a, k, p.side)
                  : rank(3, n, r, k, a, 1 - p.side);
  if (p.side)
    v = -v;
  return v > 0 ? v - 1 : -1;
}
void trace(int key, int d, const std::string &path) {
  std::ofstream out;
  out.exceptions(std::ios::badbit | std::ios::failbit);
  out.open(path);
  out << "fen,plies_left,legal_moves,distance_optimal_moves,move,capture\n";
  auto sq = [](int s) {
    return std::string{char('a' + s % 8), char('1' + s / 8)};
  };
  auto p = board(key, 0);
  int h = 0, mat = -1;
  for (int ply = 0; d > 0; ++ply, --d) {
    if (value(p, h, mat) != d)
      throw std::runtime_error("line rank");
    auto ml = anti::legal(p);
    int best = -1, choices = 0, transition = mat;
    for (int j = 0; j < ml.count; ++j) {
      auto m = ml.items[j];
      int victim = p.squares[m.to];
      int child = mat;
      if (mat < 0 && victim) {
        bool king = anti::kind(victim) == anti::King;
        child = p.side ? (king ? 3 : 2) : (king ? 1 : 0);
      }
      int v = !victim && h == 99
                  ? -1
                  : value(anti::play(p, m), victim ? 0 : h + 1, child);
      if (p.side ? (v < 0 || v >= d) : (v >= 0 && v < d - 1))
        throw std::runtime_error("superior alternative at " + fen(p, h, ply));
      if (v == d - 1) {
        if (best < 0) {
          best = j;
          transition = child;
        }
        ++choices;
      }
    }
    if (best < 0)
      throw std::runtime_error("continuation missing at " + fen(p, h, ply));
    auto m = ml.items[best];
    out << fen(p, h, ply) << "," << d << "," << ml.count << "," << choices
        << "," << sq(m.from) << sq(m.to) << "," << int(p.squares[m.to] != 0)
        << "\n";
    mat = transition;
    h = p.squares[m.to] ? 0 : h + 1;
    p = anti::play(p, m);
  }
  if (p.side || anti::legal(p).count || value(p, h, mat))
    throw std::runtime_error("nonterminal");
}
// First-capture arrival ply. Zero means no White win even when
// later clocks are ignored. Values are computed for both turns.
Byte arrives[2];
int first(const anti::Position &p) {
  int a = 64, b = 64, r = 64, n = 64, k = 64;
  for (int s = 0; s < 64; ++s) {
    int pc = p.squares[s];
    if (pc == anti::King)
      (a == 64 ? a : b) = s;
    else if (pc == (anti::King | 8))
      k = s;
    else if (pc & 8)
      n = s;
    else if (pc)
      r = s;
  }
  return arrives[p.side][State::code(r, n, k, a, b)];
}
void firstLines(const std::string &path) {
  std::ofstream out;
  out.exceptions(std::ios::badbit | std::ios::failbit);
  out.open(path);
  out << "example,fen,plies_until_capture,legal_moves,optimal_moves,move,"
         "capture\n";
  int n = 0;
  const int depth = swapSides ? 112 : 110;
  for (int u = 0; u < size; ++u) {
    if (arrives[0][u] != depth)
      continue;
    State x(u);
    if (x.weight() == 4) {
      auto tr = [](int s) { return 8 * (s % 8) + s / 8; };
      int other = State::code(tr(x.r), tr(x.n), x.k, tr(x.a), tr(x.b));
      if (other == u || arrives[0][other] != depth)
        throw std::runtime_error("reflection mismatch");
      if (other < u)
        continue;
    }
    ++n;
    auto p = board(u, 0);
    auto sq = [](int s) {
      return std::string{char('a' + s % 8), char('1' + s / 8)};
    };
    for (int d = depth; d > 0; --d) {
      if (first(p) != d)
        throw std::runtime_error("first-capture distance");
      auto legal = anti::legal(p);
      int best = -1, choices = 0;
      for (int j = 0; j < legal.count; ++j) {
        auto m = legal.items[j];
        bool cap = p.squares[m.to] != 0;
        if (cap != (d == 1))
          throw std::runtime_error("capture timing");
        if (!cap) {
          int v = first(anti::play(p, m));
          if ((!p.side && v && v < d - 1) || (p.side && (!v || v > d - 1)))
            throw std::runtime_error("shorter first capture");
          if (v != d - 1)
            continue;
        }
        if (best < 0)
          best = j;
        ++choices;
      }
      if (best < 0)
        throw std::runtime_error("missing first-capture move");
      auto m = legal.items[best];
      out << n << "," << fen(p, 0, depth - d) << "," << d << "," << legal.count
          << "," << choices << "," << sq(m.from) << sq(m.to) << "," << (d == 1)
          << "\n";
      p = anti::play(p, m);
    }
  }
  if (n != (swapSides ? 3 : 1))
    throw std::runtime_error("unexpected first-capture examples");
}
void solve() {
  for (auto &v : arrives)
    v.resize(size);
  Row w(size), b(size), nextW(size), nextB(size), flags(size);
  std::cout << "quiet_allowance,turn,white_wins,new_direct,dtm,"
               "positions_at_max,first_new_id,direct,first_new_fen,max_fen\n";
  for (int t = 0; t <= 180; ++t) {
    Stats ws, bs;
    int errors = 0;
#pragma omp parallel reduction(+ : errors)
    {
      Stats wx, bx;
#pragma omp for schedule(dynamic, 8192)
      for (int u = 0; u < size; ++u) {
        if (t && flags[u] == 0)
          continue;
        State x(u);
        if (!t) {
          if (!x.valid())
            continue;
          flags[u] = 1 + 2 * x.whiteMust() + 4 * x.blackMust();
        }
        int a =
            flags[u] & 2 ? (t ? w[u] : x.takeWhite()) : (t ? x.white(u, b) : 0);
        int z =
            flags[u] & 4 ? (t ? b[u] : x.takeBlack()) : (t ? x.black(u, w) : 0);
        if ((w[u] && (!a || a > w[u])) || (b[u] && (!z || z > b[u])))
          ++errors;
        if (a && !w[u])
          arrives[0][u] = t + 1;
        if (z && !b[u])
          arrives[1][u] = t + 1;
        nextW[u] = a;
        nextB[u] = z;
        wx.record(u, a, w[u], x.weight());
        bx.record(u, z, b[u], x.weight());
      }
#pragma omp critical
      {
        ws.merge(wx);
        bs.merge(bx);
      }
    }
    if (errors)
      throw std::runtime_error("monotonicity");
    w.swap(nextW);
    b.swap(nextB);
    for (int s = 0; s < 2; ++s) {
      auto &a = s ? bs : ws;
      std::cout << t << "," << (s ? "b" : "w") << "," << a.count << ","
                << a.added << "," << a.peak << "," << a.maxCount << ","
                << a.example << "," << a.direct << ","
                << (a.example < 0 ? "" : fen(board(a.example, s), 0, 0)) << ","
                << fen(board(a.id, s), t > 99 ? 0 : 99 - t, 0) << std::endl;
    }
    if (t < 100 && t % 2) {
      auto &v = saved[t / 2];
      v.resize(size);
#pragma omp parallel for
      for (int j = 0; j < size; ++j)
        v[j] = w[j] == hidden ? 0 : w[j];
    }
    if (t == 99) {
      if (swapSides ? (ws.count != 275477500 || bs.count != 145672928 ||
                       ws.peak != 176 || bs.peak != 175)
                    : (ws.count != 221217252 || bs.count != 94494012 ||
                       ws.peak != 144 || bs.peak != 143))
        throw std::runtime_error("fresh mismatch");
      root = ws.id;
    }
    if (t >= 100 && !(ws.added + bs.added)) {
      if (swapSides ? (ws.direct != 275483964 || bs.direct != 145681152)
                    : (ws.direct != 221231820 || bs.direct != 94502364))
        throw std::runtime_error("unclocked mismatch");
      return;
    }
  }
  throw std::runtime_error("distance bound exceeded");
}
} // namespace rook
#ifndef ROOK_LIBRARY
int main(int argc, char **argv) try {
  if (argc != 5 ||
      (std::string(argv[2]) != "NKKvRK" && std::string(argv[2]) != "RKKvNK"))
    throw std::runtime_error(
        "usage: rook RAW_DIR RKKvNK|NKKvRK LINE.csv FIRST.csv");
  rook::swapSides = std::string(argv[2]) == "NKKvRK";
  rook::init(argv[1]);
  if (rook::swapSides)
    rook::prepare();
  rook::solve();
  rook::firstLines(argv[4]);
  rook::trace(rook::root, rook::swapSides ? 176 : 144, argv[3]);
} catch (const std::exception &e) {
  std::cerr << e.what() << "\n";
  return 1;
}
#endif
