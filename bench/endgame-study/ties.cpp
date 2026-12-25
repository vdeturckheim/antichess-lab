// Black wins in NNNvNK. Derive the best and worst forced quiet spans
// over policies restricted to locally fastest Black moves. The defender
// can take any legal reply. Use full physical boards, no symmetry quotient.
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
namespace tie {
using U = uint64_t;
constexpr int triples = 41664, size = 64 * 64 * triples,
              rawSize = 2 * 65 * 65 * 65 * 65;
struct Trio {
  int a[3];
  U pieces, hits;
  unsigned count;
  uint16_t quiet[24];
};
struct Score {
  uint8_t dtm, lo, hi;
  bool operator==(const Score &) const = default;
};
std::vector<Score> white(size), black(size);
std::vector<uint8_t> pending(size);
Trio tri[triples]{};
U knight[64], king[64];
std::vector<int16_t> ranks[3];
std::array<std::vector<int>, 128> levels;
U bit(int s) { return U(1) << s; }
int pop(U &v) {
  int s = std::countr_zero(v);
  v &= v - 1;
  return s;
}
int trio(int x, int y, int z) {
  if (x > y)
    std::swap(x, y);
  if (y > z)
    std::swap(y, z);
  if (x > y)
    std::swap(x, y);
  return x + y * (y - 1) / 2 + z * (z - 1) * (z - 2) / 6;
}
int id(int x, int n, int k) { return x + triples * (n + 64 * k); }
void init(const std::string &dir) {
  const char *names[] = {"NNNvK", "NNNvN", "NNvNK"};
  for (int i = 0; i < 3; ++i) {
    std::ifstream f(dir + "/" + names[i] + ".i16", std::ios::binary);
    auto &v = ranks[i];
    v.resize(rawSize);
    if (!f.read(reinterpret_cast<char *>(v.data()), rawSize * 2) ||
        f.peek() != EOF)
      throw std::runtime_error("bad Atlas input");
  }
  for (int a = 0; a < 64; ++a)
    for (int b = 0; b < 64; ++b) {
      int x = std::abs(a % 8 - b % 8), y = std::abs(a / 8 - b / 8);
      if (x * y == 2)
        knight[a] |= bit(b);
      if (std::max(x, y) == 1)
        king[a] |= bit(b);
    }
  for (int c = 2; c < 64; ++c)
    for (int b = 1; b < c; ++b)
      for (int a = 0; a < b; ++a) {
        Trio &t = tri[trio(a, b, c)];
        t.a[0] = a;
        t.a[1] = b;
        t.a[2] = c;
        t.pieces = bit(a) | bit(b) | bit(c);
        t.hits = knight[a] | knight[b] | knight[c];
        for (int j = 0; j < 3; ++j) {
          U dest = knight[t.a[j]] & ~t.pieces;
          while (dest)
            t.quiet[t.count++] =
                trio(pop(dest), t.a[(j + 1) % 3], t.a[(j + 2) % 3]);
        }
      }
}
int takeWhite(int x, int n, int k) {
  const auto &t = tri[x];
  int d = 0;
  for (int j = 0; j < 3; ++j) {
    int a = t.a[j];
    for (int v : {n, k})
      if (knight[a] & bit(v)) {
        auto &child = tri[trio(v, t.a[(j + 1) % 3], t.a[(j + 2) % 3])];
        int q =
            child.a[0] + 65 * (n + k - v + 65 * (child.a[1] + 65 * child.a[2]));
        int r = ranks[v == n ? 0 : 1][2 * q + 1];
        if (r <= 0)
          return 0;
        d = std::max(d, r);
      }
  }
  return d;
}
int takeBlack(int x, int n, int k) {
  const auto &t = tri[x];
  int d = 0;
  for (int j = 0; j < 3; ++j) {
    int a = t.a[j], b = t.a[(j + 1) % 3], c = t.a[(j + 2) % 3];
    if (b > c)
      std::swap(b, c);
    for (int z = 0; z < 2; ++z)
      if ((z ? king[k] : knight[n]) & bit(a)) {
        int q = b + 65 * ((z ? n : a) + 65 * (c + 65 * (z ? a : k)));
        int r = -ranks[2][2 * q];
        if (r > 0 && (!d || r < d))
          d = r;
      }
  }
  return d;
}
void seed() {
  for (int k = 0; k < 64; ++k)
    for (int n = 0; n < 64; ++n)
      if (n != k) {
        U enemies = bit(k) | bit(n), hits = knight[n] | king[k];
        for (int x = 0; x < triples; ++x) {
          const auto &t = tri[x];
          if (t.pieces & enemies)
            continue;
          int key = id(x, n, k);
          if (t.hits & enemies) {
            int d = takeWhite(x, n, k);
            if (d) {
              white[key].dtm = d;
              levels.at(d).push_back(key);
            }
          } else
            pending[key] = t.count;
          if (t.pieces & hits) {
            int d = takeBlack(x, n, k);
            if (d) {
              black[key].dtm = d;
              levels.at(d).push_back(key);
            }
          }
        }
      }
}
// A White loss is certified only when all legal replies lose. Since
// each edge is visited in DTM order, the last one gives the longest line.
void backToWhite(int key, int d) {
  int x = key % triples;
  int base = key - x;
  auto s = black[key];
  const auto &t = tri[x];
  for (unsigned j = 0; j < t.count; ++j) {
    int u = base + t.quiet[j];
    if (!pending[u])
      continue;
    Score &p = white[u];
    p.lo = std::max<int>(p.lo, 1 + s.lo);
    p.hi = std::max<int>(p.hi, 1 + s.hi);
    if (!--pending[u]) {
      p.dtm = d + 1;
      levels.at(d + 1).push_back(u);
    }
  }
}
// The first winning Black reply fixes DTM. All ties at this distance
// arrive before propagation to the next level, so accumulate both extremes.
void backToBlack(int key, int d) {
  int x = key % triples, n = (key / triples) % 64, k = key / (64 * triples);
  const auto &t = tri[x];
  auto s = white[key];
  auto put = [&](int u) {
    auto &p = black[u];
    if (!p.dtm) {
      p.dtm = d + 1;
      p.lo = s.lo + 1;
      p.hi = s.hi + 1;
      levels.at(d + 1).push_back(u);
    } else if (p.dtm == d + 1) {
      p.lo = std::min<int>(p.lo, 1 + s.lo);
      p.hi = std::max<int>(p.hi, 1 + s.hi);
    }
  };
  if (!(t.pieces & king[k])) {
    U origins = knight[n] & ~(t.pieces | bit(k) | t.hits);
    while (origins)
      put(id(x, pop(origins), k));
  }
  if (!(t.pieces & knight[n])) {
    U origins = king[k] & ~(t.pieces | bit(n));
    while (origins) {
      int a = pop(origins);
      if (!(king[a] & t.pieces))
        put(id(x, n, a));
    }
  }
}
void solve() {
  seed();
  for (int d = 1; d < int(levels.size()); ++d) {
    if (d % 2)
      for (int u : levels[d])
        backToBlack(u, d);
    else
      for (int u : levels[d])
        backToWhite(u, d);
    std::vector<int>().swap(levels[d]);
  }
}
anti::Position decode(int u, int side) {
  anti::Position p{};
  p.side = side;
  p.squares[u / (64 * triples)] = 8 | anti::King;
  p.squares[u / triples % 64] = 8 | anti::Knight;
  for (int s : tri[u % triples].a)
    p.squares[s] = anti::Knight;
  return p;
}
std::string fen(const anti::Position &p, int h) {
  std::string s;
  for (int r = 7; r >= 0; --r) {
    int blanks = 0;
    for (int c = 0; c < 8; ++c) {
      int v = p.squares[8 * r + c];
      if (!v) {
        ++blanks;
        continue;
      }
      if (blanks)
        s += char('0' + blanks);
      blanks = 0;
      s += " PNBRQK  pnbrqk"[v];
    }
    if (blanks)
      s += char('0' + blanks);
    if (r)
      s += '/';
  }
  return s + (p.side ? " b" : " w") + " - - " + std::to_string(h) + " " +
         std::to_string(h / 2 + 1);
}
std::string uci(anti::Move m) {
  auto square = [](int s) {
    return std::string{char('a' + s % 8), char('1' + s / 8)};
  };
  return square(m.from) + square(m.to);
}
int after(int key, anti::Move m) {
  int x = key % triples, n = key / triples % 64, k = key / (64 * triples);
  if (m.from == n)
    n = m.to;
  else if (m.from == k)
    k = m.to;
  else {
    int a[3];
    for (int j = 0; j < 3; ++j)
      a[j] = tri[x].a[j] == m.from ? m.to : tri[x].a[j];
    x = trio(a[0], a[1], a[2]);
  }
  return id(x, n, k);
}
// Fresh four-piece ranks also suffice after a late capture. Even the
// longest decisive continuation in these three tables takes just 49 plies.
int captured(const anti::Position &p, anti::Move m) {
  auto q = anti::play(p, m);
  int w[3], a = 0, n = -1, k = -1;
  for (int s = 0; s < 64; ++s) {
    if (q.squares[s] == anti::Knight)
      w[a++] = s;
    else if (q.squares[s] == (anti::Knight | 8))
      n = s;
    else if (q.squares[s] == (anti::King | 8))
      k = s;
  }
  if (a == 3) {
    int z = std::max(n, k);
    int key = w[0] + 65 * (z + 65 * (w[1] + 65 * w[2]));
    return std::max(0, int(ranks[n < 0 ? 0 : 1][2 * key + 1]));
  }
  int key = w[0] + 65 * (n + 65 * (w[1] + 65 * k));
  return std::max(0, -ranks[2][2 * key]);
}
Score forward(const anti::Position &p, int key) {
  auto ml = anti::legal(p);
  Score best{};
  for (int j = 0; j < ml.count; ++j) {
    auto m = ml.items[j];
    bool cap = p.squares[m.to];
    Score v{};
    if (cap)
      v.dtm = captured(p, m);
    else {
      v = (p.side ? white : black)[after(key, m)];
      if (v.dtm) {
        ++v.dtm;
        ++v.lo;
        ++v.hi;
      }
    }
    if (!p.side) {
      if (!v.dtm)
        return {};
      best.dtm = std::max(best.dtm, v.dtm);
      best.lo = std::max(best.lo, v.lo);
      best.hi = std::max(best.hi, v.hi);
    } else if (v.dtm) {
      if (!best.dtm || v.dtm < best.dtm)
        best = v;
      else if (v.dtm == best.dtm) {
        best.lo = std::min(best.lo, v.lo);
        best.hi = std::max(best.hi, v.hi);
      }
    }
  }
  return best;
}
void verify() {
  int errors = 0, positions = 0;
#pragma omp parallel for schedule(dynamic, 8192)                               \
    reduction(+ : errors, positions)
  for (int i = 0; i < size; ++i) {
    int n = i / triples % 64, k = i / (64 * triples);
    if (k == n || tri[i % triples].pieces & (bit(n) | bit(k)))
      continue;
    for (int side = 0; side < 2; ++side) {
      auto v = (side ? black : white)[i];
      auto want = forward(decode(i, side), i);
      if (v.dtm != want.dtm || (v.dtm && v != want))
        ++errors;
      ++positions;
    }
  }
  std::cerr << "forward checks=" << positions << " errors=" << errors << "\n";
  if (positions != 304980480 || errors)
    throw std::runtime_error("Bellman violation");
}
// Exhaustive clocked minimax at the final fork. Use no five-piece ranks
// here. Zero denotes failure to force a Black win.
int deadline(const anti::Position &p, int h) {
  auto ml = anti::legal(p);
  int best = 0;
  for (int j = 0; j < ml.count; ++j) {
    auto m = ml.items[j];
    int v;
    if (p.squares[m.to])
      v = captured(p, m);
    else {
      if (h == 99)
        return 0;
      v = deadline(anti::play(p, m), h + 1);
      if (v)
        ++v;
    }
    if (!p.side) {
      if (!v)
        return 0;
      best = std::max(best, v);
    } else if (v && (!best || v < best))
      best = v;
  }
  return best;
}
void show(int key, int side, const std::string &dir) {
  std::ofstream line(dir + "/ties-line.csv"), choices(dir + "/ties-choice.csv");
  line.exceptions(std::ios::badbit | std::ios::failbit);
  choices.exceptions(std::ios::badbit | std::ios::failbit);
  line << "fen,dtm,quiet_best,quiet_worst,move,policy\n";
  choices << "fen,move,dtm,quiet_best,quiet_worst,clocked\n";
  bool fork = false;
  for (int h = 0; h < 100; ++h) {
    auto p = decode(key, side);
    auto score = (side ? black : white)[key];
    auto moves = anti::legal(p);
    int pick = -1;
    int value = fork ? score.lo : score.hi;
    bool split = side && !fork;
    bool dangerous = false;
    for (int j = 0; j < moves.count; ++j) {
      auto v = (side ? white : black)[after(key, moves.items[j])];
      if (side && score.dtm != v.dtm + 1)
        continue;
      if (1 + (fork ? v.lo : v.hi) == value)
        pick = j;
      if (split && 1 + h + v.lo >= 100)
        dangerous = true;
    }
    if (dangerous) {
      std::cerr << "fork " << fen(p, h) << " d=" << int(score.dtm) << "\n";
      for (int j = 0; j < moves.count; ++j) {
        auto m = moves.items[j];
        auto v = white[after(key, m)];
        if (!v.dtm)
          continue;
        if (h != 94)
          throw std::runtime_error("unexpected fork depth");
        int d = deadline(anti::play(p, m), h + 1);
        choices << fen(p, h) << "," << uci(m) << "," << v.dtm + 1 << ","
                << v.lo + 1 << "," << v.hi + 1 << "," << (d ? d + 1 : 0)
                << "\n";
        if (score.dtm == v.dtm + 1 && 1 + h + v.lo >= 100)
          pick = j;
      }
      fork = true;
    }
    if (pick < 0 || p.squares[moves.items[pick].to])
      throw std::runtime_error("missing strategy");
    auto m = moves.items[pick];
    line << fen(p, h) << "," << int(score.dtm) << "," << int(score.lo) << ","
         << int(score.hi) << "," << uci(m) << ","
         << (dangerous ? "fork"
             : fork    ? "best"
                       : "worst")
         << "\n";
    key = after(key, m);
    side ^= 1;
  }
  if (!fork)
    throw std::runtime_error("fork missing");
}
} // namespace tie
int main(int argc, char **argv) try {
  using namespace tie;
  if (argc != 3 && (argc != 4 || std::string(argv[3]) != "--verify"))
    throw std::runtime_error("usage: ties RAW_DIR OUTPUT_DIR [--verify]");
  init(argv[1]);
  solve();
  if (argc == 4)
    verify();
  show(3049626, 1, argv[2]);
  std::cout << "fen,dtm,quiet_best,quiet_worst\n";
  for (int side = 0; side <= 1; ++side) {
    int wins = 0, none = 0, mixed = 0, peak = 0;
    auto &v = side ? black : white;
    for (int u = 0; u < size; ++u)
      if (v[u].dtm) {
        ++wins;
        peak = std::max(peak, int(v[u].dtm));
        if (v[u].lo >= 100)
          ++none;
        else if (v[u].hi >= 100) {
          ++mixed;
          std::cout << fen(decode(u, side), 0) << "," << int(v[u].dtm) << ","
                    << int(v[u].lo) << "," << int(v[u].hi) << "\n";
        }
      }
    if (wins != (side ? 116037100 : 61022292) || none ||
        mixed != (side ? 24 : 184) || peak != (side ? 106 : 107))
      throw std::runtime_error("totals");
    std::cerr << side << " " << wins << " " << none << " " << mixed << " "
              << peak << "\n";
  }
} catch (const std::exception &e) {
  std::cerr << e.what() << "\n";
  return 1;
}
