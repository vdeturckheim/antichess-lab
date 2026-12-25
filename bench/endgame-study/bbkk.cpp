// Independent first-capture reachability for BBKKvK. No five-piece input,
// board-symmetry reduction or GPU. A second move generator checks the line.
#include <algorithm>
#include <array>
#include <bit>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>
using U = uint64_t;
using Queue = std::vector<int>;
constexpr int pairs = 2016, slots = 64 * pairs * pairs;
constexpr int table = 2 * 65 * 65 * 65 * 65;
struct Duo {
  int a, b;
};
Duo duos[pairs];
int id[64][64];
U king[64], bishop[64], between[64][64];
std::vector<int16_t> bkk(table), bbk(table);
std::vector<uint8_t> missing(slots), won(slots);
U bit(int s) { return U(1) << s; }
int pop(U &v) {
  int t = std::countr_zero(v);
  v &= v - 1;
  return t;
}
void read(const std::string &path, std::vector<int16_t> &v) {
  std::ifstream f(path, std::ios::binary);
  if (!f.read(reinterpret_cast<char *>(v.data()), table * 2) || f.peek() != EOF)
    throw std::runtime_error("invalid input " + path);
}
void init(const std::string &dir) {
  read(dir + "/BKKvK.i16", bkk);
  read(dir + "/BBKvK.i16", bbk);
  int next = 0;
  for (int a = 0; a < 64; ++a) {
    for (int b = 0; b < a; ++b) {
      id[b][a] = id[a][b] = next;
      duos[next++] = {b, a};
    }
    for (int b = 0; b < 64; ++b)
      if (a != b) {
        int dx = b % 8 - a % 8, dy = b / 8 - a / 8;
        if (std::max(std::abs(dx), std::abs(dy)) == 1)
          king[a] |= bit(b);
        if (std::abs(dx) != std::abs(dy))
          continue;
        bishop[a] |= bit(b);
        int step = (dx > 0 ? 1 : -1) + (dy > 0 ? 8 : -8);
        for (int s = a + step; s != b; s += step)
          between[a][b] |= bit(s);
      }
  }
}
// x indexes two bishops, y two kings, z the black king.
int code(int x, int y, int z) { return (z * pairs + x) * pairs + y; }
bool good(const std::vector<int16_t> &v, int a, int b, int c, int z) {
  return v[2 * (a + 65 * (z + 65 * (b + 65 * c)))] > 0;
}
Queue seed() {
  Queue q;
  for (int z = 0; z < 64; ++z) {
    U m = king[z];
    int n = std::popcount(m);
    for (int x = 0; x < pairs; ++x) {
      auto [a, b] = duos[x];
      if (a == z || b == z)
        continue;
      U occupied = bit(z) | bit(a) | bit(b);
      for (int y = 0; y < pairs; ++y) {
        auto [c, d] = duos[y];
        if (occupied & (bit(c) | bit(d)))
          continue;
        int u = code(x, y, z);
        if (!(m & (occupied | bit(c) | bit(d)))) {
          missing[u] = n;
          continue;
        }
        if ((m & bit(a)) && !good(bkk, b, c, d, a))
          continue;
        if ((m & bit(b)) && !good(bkk, a, c, d, b))
          continue;
        if ((m & bit(c)) && !good(bbk, a, b, d, c))
          continue;
        if ((m & bit(d)) && !good(bbk, a, b, c, d))
          continue;
        missing[u] = 128;
        q.push_back(u);
      }
    }
  }
  return q;
}
// After a Black quiet move to a White win, one more reply is covered.
// Every origin with a forced Black capture already has its direct result.
void defend(int key, Queue &next, int distance) {
  int y = key % pairs, x = (key / pairs) % pairs, z = key / (pairs * pairs);
  U origins = king[z];
  while (origins) {
    int u = code(x, y, pop(origins));
    if (missing[u] && missing[u] < 128 && !--missing[u]) {
      missing[u] = 128 + distance;
      next.push_back(u);
    }
  }
}
bool attacks(int a, int z, U occupied) {
  return (bishop[a] & bit(z)) && !(between[a][z] & occupied);
}
void offer(int key, Queue &next, int distance) {
  int y = key % pairs, x = (key / pairs) % pairs, z = key / (pairs * pairs);
  auto [a, b] = duos[x];
  auto [c, d] = duos[y];
  U occ = bit(a) | bit(b) | bit(c) | bit(d) | bit(z);
  auto claim = [&](int u) {
    if (!won[u]) {
      won[u] = distance;
      next.push_back(u);
    }
  };
  // A reverse candidate is illegal if White was compelled to take the
  // last enemy. Check for discovered attacks on the reconstructed board.
  if (!(king[z] & (bit(c) | bit(d)))) {
    for (int t : {a, b}) {
      int other = t == a ? b : a;
      U rest = occ ^ bit(t), origins = bishop[t] & ~occ;
      while (origins) {
        int s = pop(origins);
        if (between[t][s] & occ)
          continue;
        U p = rest | bit(s);
        if (attacks(s, z, p) || attacks(other, z, p))
          continue;
        claim(code(id[s][other], y, z));
      }
    }
  }
  for (int t : {c, d}) {
    int other = t == c ? d : c;
    if (king[z] & bit(other))
      continue;
    U rest = occ ^ bit(t), origins = king[t] & ~occ & ~king[z];
    while (origins) {
      int s = pop(origins);
      U p = rest | bit(s);
      if (attacks(a, z, p) || attacks(b, z, p))
        continue;
      claim(code(x, id[s][other], z));
    }
  }
}
int diagram(int key, std::ostream &out) {
  int y = key % pairs, x = (key / pairs) % pairs, z = key / (pairs * pairs);
  auto [a, b] = duos[x];
  auto [c, d] = duos[y];
  if ((a + a / 8 + b + b / 8) % 2 ||
      (z % 8 != 0 && z % 8 != 7 && z / 8 != 0 && z / 8 != 7))
    throw std::runtime_error("unexpected maximum configuration");
  int stabilizer = 0;
  for (int t = 0; t < 8; ++t) {
    auto map = [t](int s) {
      if (t & 1)
        s ^= 7;
      if (t & 2)
        s ^= 56;
      return t & 4 ? 8 * (s % 8) + s / 8 : s;
    };
    int other = code(id[map(a)][map(b)], id[map(c)][map(d)], map(z));
    if (other < key)
      return 0;
    stabilizer += other == key;
  }
  char board[64]{};
  board[a] = board[b] = 'B';
  board[c] = board[d] = 'K';
  board[z] = 'k';
  for (int r = 7; r >= 0; --r) {
    int n = 0;
    for (int f = 0; f < 8; ++f) {
      char pc = board[8 * r + f];
      if (!pc) {
        ++n;
        continue;
      }
      if (n)
        out << n;
      n = 0;
      out << pc;
    }
    if (n)
      out << n;
    if (r)
      out << "/";
  }
  int orbit = 8 / stabilizer;
  out << " w - - 0 1," << orbit << "," << ((a + a / 8 + b + b / 8) & 1) << "\n";
  return orbit;
}
#include "bbkk-verify.hpp"
int main(int argc, char **argv) try {
  if (argc != 4 && (argc != 5 || std::string(argv[4]) != "--verify"))
    throw std::runtime_error(
        "usage: bbkk RAW_DIR DIAGRAMS.csv LINE.csv [--verify]");
  init(argv[1]);
  Queue current = seed(), next;
  std::cout << "quiet_plies,turn,white_wins_at_distance,cumulative_for_turn\n";
  size_t total[2] = {};
  int q = 0;
  while (!current.empty()) {
    total[q % 2] += current.size();
    std::cout << q << "," << (q % 2 ? "w" : "b") << "," << current.size() << ","
              << total[q % 2] << "\n";
    if (q >= 126)
      throw std::runtime_error("distance range");
    next.clear();
    if (q % 2)
      for (int k : current)
        defend(k, next, q + 1);
    else
      for (int k : current)
        offer(k, next, q + 1);
    if (next.empty())
      break;
    current.swap(next);
    ++q;
  }
  if (q != 95 || total[0] != 15201820 || total[1] != 41303152 ||
      current.size() != 1892)
    throw std::runtime_error("disagreement with clock layers at " +
                             std::to_string(q));
  line(argv[3]);
  if (argc == 5)
    forwardAudit();
  std::ofstream out;
  out.exceptions(std::ios::failbit | std::ios::badbit);
  out.open(argv[2]);
  out << "fen,orbit,opposite_color_bishops\n";
  std::sort(current.begin(), current.end());
  int n = 0;
  for (int k : current)
    n += diagram(k, out);
  if (n != 1892)
    throw std::runtime_error("orbit coverage");
} catch (const std::exception &e) {
  std::cerr << e.what() << "\n";
  return 1;
}
