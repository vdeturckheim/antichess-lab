// Exhaust all DTM positions with possible long first-capture waits.
#include "../../../src/board.hpp"
#include "../../../src/fen.hpp"
#include <algorithm>
#include <array>
#include <bit>
#include <chrono>
#include <fcntl.h>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <string>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>
#include <unordered_map>
#include <vector>
using U = uint64_t;
using namespace anti;
U c[65][8], span;
int n, whiteType = King;
const int16_t *table;
void init() {
  for (int i = 0; i <= 64; i++) {
    c[i][0] = 1;
    for (int j = 1; j <= std::min(i, 7); j++)
      c[i][j] = c[i - 1][j] + c[i - 1][j - 1];
  }
}

Position decode(U u) {
  Position p{};
  p.side = u % 2;
  int quadrant = u / 2 / span;
  int k = quadrant % 4 + 8 * (quadrant / 4);
  p.squares[k] = King + 8;
  U left = u / 2 % span;
  int sq = 63;
  for (int i = n; i >= 1; i--) {
    while (c[sq][i] > left)
      --sq;
    if (sq == k)
      throw std::runtime_error("overlap");
    p.squares[sq] = whiteType;
    left -= c[sq][i];
    --sq;
  }
  if (left)
    throw std::runtime_error("colex");
  return p;
}
U encode(const Position &p) {
  int k = 0;
  while (k < 64 && p.squares[k] != King + 8)
    ++k;
  if (k == 64)
    throw std::runtime_error("missing king");
  int flip = (k % 8 < 4 ? 0 : 7) ^ (k < 32 ? 0 : 56);
  k ^= flip;
  U u = (k % 8 + 4 * (k / 8)) * span;
  int j = 0;
  for (int i = 0; i < 64; i++)
    if (p.squares[i ^ flip] == whiteType)
      u += c[i][++j];
  if (j != n)
    throw std::runtime_error("miscount");
  return 2 * u + p.side;
}
int bound(U u) {
  int d = table[u];
  bool whiteWin = (d > 0) == (u % 2 == 0);
  return std::abs(d) - 1 - (whiteWin ? 2 * (n - 1) : 0);
}
struct Window {
  int low = 0, high = 255;
};
std::unordered_map<U, Window> cache;
U visits;
bool all;
bool safe(U u, int limit) {
  if (!limit)
    return false;
  int d = table[u];
  if (!d || bound(u) < 1)
    throw std::runtime_error("rank");
  if (bound(u) <= limit)
    return true;
  auto &record = cache[u];
  if (record.low >= limit)
    return false;
  if (record.high <= limit)
    return true;
  ++visits;
  auto p = decode(u);
  if (encode(p) != u)
    throw std::runtime_error("inverse");
  auto ml = legal(p);
  if (!ml.count)
    throw std::runtime_error("stalemate");
  if (!p.squares[ml.items[0].to]) {
    int choices = 0;
    for (int j = 0; j < ml.count; j++) {
      U child = encode(play(p, ml.items[j]));
      int v = table[child];
      if (d > 0 && v != 1 - d)
        continue;
      if (d < 0 && (v <= 0 || v >= -d))
        throw std::runtime_error("loss rank");
      ++choices;
      bool ok = safe(child, limit - 1);
      if (!all && d > 0) {
        if (ok) {
          record.high = limit;
          return true;
        }
      } else if (!ok) {
        record.low = limit;
        return false;
      }
    }
    if (!choices)
      throw std::runtime_error("no choice");
    if (!all && d > 0) {
      record.low = limit;
      return false;
    }
  }
  record.high = limit;
  return true;
}

U boardIndex(const Board &b) {
  int s = low(b.side[1]), x = s % 8, y = s / 8;
  U a = b.side[0];
  if (y >= 4) {
    a = __builtin_bswap64(a);
    y = 7 - y;
  }
  if (x >= 4) {
    U rev = 0;
    for (U v = a; v; v &= v - 1)
      rev |= U(1) << (low(v) ^ 7);
    a = rev;
    x = 7 - x;
  }
  U r = c[64][n] * (x + 4 * y);
  int j = 0;
  while (a) {
    r += c[low(a)][++j];
    a &= a - 1;
  }
  if (j != n)
    throw std::runtime_error("occupancy");
  return 2 * r + b.turn;
}
// Independently check every successful and failed cached budget on a
// bitboard graph. A Window states low < deadline <= high. Each legal
// child supplies a certified interval. Parent intervals must be implied
// by those children, whose unclocked distances strictly decrease.
void audit() {
  for (auto [u, w] : cache) {
    Board b(decode(u));
    if (boardIndex(b) != u || w.low >= w.high)
      throw std::runtime_error("invalid window");
    int v = table[u];
    Expansion ml;
    expand(b, tables, ml);
    if (ml.count <= 0 || ml.count > 64)
      throw std::runtime_error("move list");
    if (bit(ml.moves[0].to) & b.side[1 - b.turn]) {
      if (w.low != 0 || w.high < 1)
        throw std::runtime_error("capture");
      continue;
    }
    bool useMin = !all && v > 0;
    int a = useMin ? 255 : 0, z = a, best = 0;
    for (int j = 0; j < ml.count; j++) {
      U child = boardIndex(b.after(ml.moves[j]));
      int r = table[child];
      if (v > 0 && r != 1 - v)
        continue;
      if (v < 0 && (r <= 0 || r >= -v))
        throw std::runtime_error("bad child");
      best = std::max(best, abs(r));
      int lo = 1;
      int hi = abs(r) - 1;
      if ((r > 0) == (b.turn == 1))
        hi -= 2 * (n - 1);
      if (auto it = cache.find(child); it != cache.end()) {
        lo = it->second.low + 1;
        hi = std::min(hi, it->second.high);
      }
      if (lo > hi)
        throw std::runtime_error("impossible child bound");
      a = useMin ? std::min(a, 1 + lo) : std::max(a, 1 + lo);
      z = useMin ? std::min(z, 1 + hi) : std::max(z, 1 + hi);
    }
    if (best != abs(v) - 1 || a <= w.low || z > w.high)
      throw std::runtime_error("uncertified interval");
  }
}
std::string fen(const Position &p) {
  std::string s;
  for (int r = 7; r >= 0; r--) {
    int gaps = 0;
    for (int i = 8 * r; i < 8 * r + 8; i++) {
      if (!p.squares[i]) {
        ++gaps;
        continue;
      }
      if (gaps)
        s += std::to_string(gaps);
      gaps = 0;
      s += p.squares[i] == King ? 'K' : (p.squares[i] == Knight ? 'N' : 'k');
    }
    if (gaps)
      s += std::to_string(gaps);
    if (r)
      s += '/';
  }
  return s + (p.side ? " b" : " w") + " - - 0 1";
}
std::string material() {
  return std::string(n, whiteType == Knight ? 'N' : 'K') + "vK";
}
std::ofstream bins, policies, lines;
void line(U root, int d, bool worst) {
  auto p = decode(root);
  for (int j = d; j > 0; --j) {
    U u = encode(p);
    auto ml = legal(p);
    int pick = -1, choices = 0;
    for (int k = 0; k < ml.count; k++) {
      auto m = ml.items[k];
      if (bool(p.squares[m.to]) != (j == 1))
        throw std::runtime_error("capture timing");
      if (j > 1) {
        auto q = play(p, m);
        if (table[u] > 0 && table[encode(q)] != 1 - table[u])
          continue;
        if (!safe(encode(q), j - 1) || safe(encode(q), j - 2))
          continue;
      }
      if (pick < 0)
        pick = k;
      ++choices;
    }
    if (pick < 0)
      throw std::runtime_error("line");
    auto m = ml.items[pick];
    auto square = [](int s) {
      return std::string{char('a' + s % 8), char('1' + s / 8)};
    };
    lines << material() << "," << (worst ? "all" : "some") << "," << fen(p)
          << "," << j << "," << abs(table[u]) - 1 << "," << ml.count << ","
          << choices << "," << square(m.from) << square(m.to) << "," << (j == 1)
          << "\n";
    p = play(p, m);
  }
}

void solve(std::string file, int floor) {
  span = c[64][n];
  U bytes = 64 * span;
  int fd = open(file.c_str(), O_RDONLY);
  struct stat statbuf{};
  if (fd < 0 || fstat(fd, &statbuf) || U(statbuf.st_size) != bytes)
    throw std::runtime_error("bad table: " + file);
  table = static_cast<const int16_t *>(
      mmap(nullptr, bytes, PROT_READ, MAP_PRIVATE, fd, 0));
  close(fd);
  if (table == MAP_FAILED)
    throw std::runtime_error("map");
  U wdl[2][2]{}, candidate[2]{};
  int maxD[2][2]{};
  std::vector<U> roots;
  for (U i = 0; i < 32 * span; i++) {
    int d = table[i];
    if (!d)
      continue;
    if (std::abs(d) > 127)
      throw std::runtime_error("overflow");
    int turn = i % 2, winner = turn ^ (d < 0);
    maxD[turn][winner] = std::max(maxD[turn][winner], abs(d) - 1);
    wdl[turn][winner] += 4;
    if (bound(i) > floor) {
      candidate[turn] += 4;
      roots.push_back(i);
    }
  }
  std::cerr << "n=" << n << " D white=" << maxD[0][0] << "," << maxD[1][0]
            << " black=" << maxD[0][1] << "," << maxD[1][1]
            << " roots=" << roots.size() << std::endl;
  U beyond[2][2][128]{};
  for (bool mode : {false, true}) {
    cache.clear();
    all = mode;
    visits = 0;
    int high = floor;
    U at = 0;
    for (U u : roots) {
      int d = floor;
      while (!safe(u, d)) {
        ++d;
        beyond[mode][u % 2][d - 1] += 4;
      }
      if (d > high) {
        high = d;
        at = u;
      }
    }
    if (at)
      line(at, high, mode);
    audit();
    std::cerr << "all=" << mode << " maximum_above_floor=" << (at ? high : 0)
              << " visits=" << visits << " audited=" << cache.size()
              << std::endl;
  }
  for (int t = 0; t < 2; t++) {
    bins << material() << "," << (t ? "b" : "w") << "," << wdl[t][t] << ","
         << wdl[t][1 - t] << "," << maxD[t][0] << "," << maxD[t][1] << ","
         << candidate[t] << "\n";
    for (int j = floor; j <= 100; j++) {
      policies << material() << "," << (t ? "b" : "w") << "," << j << ","
               << beyond[0][t][j] << "," << beyond[1][t][j] - beyond[0][t][j]
               << "\n";
    }
  }
  munmap((void *)table, bytes);
}
#ifndef KINGS_LIBRARY
int main(int argc, char **argv) try {
  if (argc != 3)
    throw std::runtime_error("usage: kings RANK_DIR OUTPUT_DIR");
  if (std::endian::native != std::endian::little)
    throw std::runtime_error("need little-endian");
  init();
  for (auto *p : {&bins, &policies, &lines})
    p->exceptions(std::ios::badbit | std::ios::failbit);
  std::string out = argv[2];
  bins.open(out + "/kings.csv");
  policies.open(out + "/policies.csv");
  lines.open(out + "/lines.csv");
  bins << "material,turn,wins,losses,max_white_dtm,max_black_dtm,candidates\n";
  policies
      << "material,turn,first_deadline,no_local_policy,sensitive_to_ties\n";
  lines << "material,mode,fen,until_capture,dtm,legal_moves,choices,move,"
           "capture\n";
  for (n = 1; n <= 7; n++)
    solve(std::string(argv[1]) + "/" + material() + ".i16", 87);
} catch (const std::exception &e) {
  std::cerr << e.what() << "\n";
  return 1;
}
#endif
