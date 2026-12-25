// Search every NRQKvK placement independently of the five-piece tables.
// White can win only after Black captures. At clock 97 or 98 this must
// happen on Black's first turn. Add one Black turn per round. Four-piece
// continuations have identical fresh-clock and unclocked optimal distance.
#include <algorithm>
#include <array>
#include <bit>
#include <chrono>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>
using U = uint64_t;
using Ply = uint8_t;
using Layer = std::vector<Ply>;
constexpr int size5 = 10 << 24;
constexpr int size4 = 2 * 65 * 65 * 65 * 65;
constexpr int anchor[10] = {0, 1, 2, 3, 9, 10, 11, 18, 19, 27};
U mask[4][64], beyond[64][64];
int transform[64][64], triangle[64];
std::vector<int16_t> four[4];
constexpr U bit(int s) { return U(1) << s; }
int pop(U &v) {
  int s = std::countr_zero(v);
  v &= v - 1;
  return s;
}
void init(const std::string &dir) {
  const char *names[] = {"RQKvK", "NQKvK", "NRKvK", "NRQvK"};
  for (int j = 0; j < 4; ++j) {
    four[j].resize(size4);
    std::ifstream f(dir + "/" + names[j] + ".i16", std::ios::binary);
    if (!f.read(reinterpret_cast<char *>(four[j].data()), size4 * 2) ||
        f.peek() != EOF)
      throw std::runtime_error("invalid Atlas 2 input");
    for (auto v : four[j])
      if (v > 111)
        throw std::runtime_error("unexpected distance");
  }
  for (int a = 0; a < 64; ++a) {
    int best = 64;
    for (int orient = 0; orient < 8; ++orient) {
      auto map = [orient](int s) {
        int x = s % 8, y = s / 8;
        if (orient & 1)
          std::swap(x, y);
        if (orient & 2)
          x = 7 - x;
        if (orient & 4)
          y = 7 - y;
        return 8 * y + x;
      };
      if (map(a) >= best)
        continue;
      best = map(a);
      for (int j = 0; j < 64; ++j)
        transform[a][j] = map(j);
    }
    triangle[a] = int(std::find(anchor, anchor + 10, best) - anchor);
    if (triangle[a] == 10)
      throw std::runtime_error("anchor invariant");
    for (int s = 0; s < 64; ++s) {
      int x = s % 8 - a % 8, y = s / 8 - a / 8;
      int dx = std::abs(x), dy = std::abs(y);
      if (dx * dy == 2)
        mask[0][a] |= bit(s);
      if (!dx && !dy)
        continue;
      if (std::max(dx, dy) == 1)
        mask[3][a] |= bit(s);
      if (dx && dy && dx != dy)
        continue;
      if (!dx || !dy)
        mask[1][a] |= bit(s);
      mask[2][a] |= bit(s);
      int i = s % 8, j = s / 8;
      while (unsigned(i) < 8 && unsigned(j) < 8) {
        beyond[a][s] |= bit(i + j * 8);
        i += (x > 0) - (x < 0);
        j += (y > 0) - (y < 0);
      }
    }
  }
}
struct Board {
  int a[4], king;
  U occ;
  explicit Board(int key) : king(anchor[key >> 24]), occ(bit(king)) {
    for (int j = 0; j < 4; ++j) {
      a[j] = (key >> (6 * j)) & 63;
      occ |= bit(a[j]);
    }
  }
  bool valid() const { return std::popcount(occ) == 5; }
  int quiet(int s) const {
    int r = triangle[s];
    for (int j = 3; j >= 0; --j)
      r = (r << 6) | transform[s][a[j]];
    return r;
  }
  // DTM from before the White move just played. Zero means no forced
  // White win within this deadline for the first capture.
  int black(const Layer &prev, bool first) const {
    U targets = mask[3][king];
    int worst = 0;
    if (targets & occ) {
      for (int j = 0; j < 4; ++j)
        if (targets & bit(a[j])) {
          int p[3], n = 0;
          for (int u = 0; u < 4; ++u)
            if (u != j)
              p[n++] = a[u];
          auto v = four[j][2 * (p[0] + 65 * (a[j] + 65 * (p[1] + 65 * p[2])))];
          if (v <= 0)
            return 0;
          worst = std::max(worst, v + 1);
        }
    } else {
      if (first)
        return 0;
      while (targets) {
        int v = prev[quiet(pop(targets))];
        if (!v)
          return 0;
        worst = std::max(worst, v + 2);
      }
    }
    return worst;
  }
  U attacks(int j) const {
    U m = mask[j][a[j]];
    if (j == 1 || j == 2)
      for (int k = 0; k < 4; ++k)
        if (k != j)
          m &= ~beyond[a[j]][a[k]];
    return m;
  }
  int white(int key, const Layer &after) const {
    U m[4];
    for (int j = 0; j < 4; ++j) {
      m[j] = attacks(j);
      if (m[j] & bit(king))
        return 0; // forced to take the final enemy
    }
    int best = 255;
    for (int j = 0; j < 4; ++j) {
      int base = key ^ (a[j] << (6 * j));
      U targets = m[j] & ~occ;
      while (targets) {
        int v = after[base | (pop(targets) << (6 * j))];
        if (v)
          best = std::min(best, v);
      }
    }
    return best == 255 ? 0 : best;
  }
  int weight() const { return king % 8 == king / 8 ? 4 : 8; }
  int mirror(int key) const {
    if (weight() == 8)
      return key;
    int r = key >> 24;
    for (int j = 3; j >= 0; --j)
      r = (r << 6) | ((a[j] % 8) * 8 + a[j] / 8);
    return r;
  }
  std::string fen(int h) const {
    char board[64] = {};
    board[king] = 'k';
    for (int j = 0; j < 4; ++j)
      board[a[j]] = "NRQK"[j];
    std::string s;
    for (int r = 7; r >= 0; --r) {
      int empty = 0;
      for (int f = 0; f < 8; ++f) {
        char ch = board[8 * r + f];
        if (!ch) {
          ++empty;
          continue;
        }
        if (empty)
          s += char('0' + empty);
        s += ch;
        empty = 0;
      }
      if (empty)
        s += char('0' + empty);
      if (r)
        s += '/';
    }
    return s + " w - - " + std::to_string(h) + " 1";
  }
};
#ifndef NRQ_LIBRARY
int main(int argc, char **argv) try {
  if (argc != 2)
    throw std::runtime_error("usage: peaks ATLAS2_RAW_DIR");
  init(argv[1]);
  Layer white(size5), black(size5);
  std::array<Layer, 3> earlier;
  for (int i = 0; i < 5; ++i) {
    auto start = std::chrono::steady_clock::now();
#pragma omp parallel for schedule(dynamic, 16384)
    for (int key = 0; key < size5; ++key) {
      Board b(key);
      if (b.valid())
        black[key] = b.black(white, i == 0);
    }
    U wins = 0;
    int maxD = 0;
#pragma omp parallel for schedule(dynamic, 16384) reduction(+ : wins)          \
    reduction(max : maxD)
    for (int key = 0; key < size5; ++key) {
      Board b(key);
      if (!b.valid())
        continue;
      int v = b.white(key, black);
      white[key] = v;
      if (v)
        wins += b.weight();
      maxD = std::max(maxD, v);
    }
    // Compare every early horizon against the all-clock experiment.
    constexpr int expected[] = {271360316, 285578644, 295921848, 304030216,
                                307882968};
    constexpr int maximum[] = {112, 114, 114, 116, 118};
    if (maxD != maximum[i] || wins != expected[i])
      throw std::runtime_error("clock count mismatch");
    if (i < 3)
      earlier[i] = white;
    auto elapsed =
        std::chrono::duration<double>(std::chrono::steady_clock::now() - start)
            .count();
    std::cerr << "black_turns=" << i + 1 << " white_wins=" << wins
              << " max_dtm=" << maxD << " elapsed_s=" << elapsed << "\n";
  }
  // Any 100-ply gap in the first three rounds requires unclocked DTM <=16.
  // After Black captures, at least six plies remain to take three white men.
  // Every such shortest line therefore reaches a capture within five rounds.
  std::cout << "fen,orbit,unclocked,clocked\n";
  U totals[3] = {};
  for (int key = 0; key < size5; ++key) {
    int d = white[key];
    if (!d || d > 16)
      continue;
    for (int i = 0; i < 3; ++i) {
      int v = earlier[i][key];
      if (v < d + 100)
        continue;
      Board b(key);
      int mirror = b.mirror(key);
      if (v != d + 100 || white[mirror] != d || earlier[i][mirror] != v)
        throw std::runtime_error("gap or reflection invariant");
      totals[i] += b.weight();
      if (key > mirror)
        continue;
      for (int h = 97 - 2 * i; h <= 98 - 2 * i; ++h)
        std::cout << b.fen(h) << "," << (key == mirror ? b.weight() : 8) << ","
                  << d << "," << v << "\n";
    }
  }
  for (int i = 0; i < 3; ++i)
    std::cerr << "black_turns=" << i + 1
              << " peak_placements_per_clock=" << totals[i] << "\n";
} catch (const std::exception &e) {
  std::cerr << e.what() << "\n";
  return 1;
}
#endif
