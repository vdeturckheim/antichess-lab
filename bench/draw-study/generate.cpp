#include "../../src/fen.hpp"
#include <algorithm>
#include <array>
#include <fstream>
#include <iostream>
#include <map>
#include <stdexcept>
#include <vector>
using namespace anti;
using Placement = std::array<int, 5>;
constexpr int count = 22 * 65 * 65 * 65 * 65;
constexpr int tri[] = {0, 1, 2, 3, 9, 10, 11, 18, 19, 27, 64};
constexpr int pieces[] = {Queen | 8, Knight, Bishop, Queen, King};
std::vector<int16_t> table(count);
int flip(int s, int t) {
  if (s == 64)
    return s;
  int x = (s & 7), y = s / 8;
  if (t & 1)
    x = 7 - x;
  if (t & 2)
    y = 7 - y;
  if (t & 4)
    std::swap(x, y);
  return x + 8 * y;
}
int probe(const Position &p) {
  Placement a{64, 64, 64, 64, 64};
  for (int j = 0; j < 64; j++)
    if (p.squares[j]) {
      auto k = std::find(std::begin(pieces), std::end(pieces), p.squares[j]);
      if (k == std::end(pieces))
        throw std::runtime_error("material");
      a[k - pieces] = j;
    }
  for (int t = 0; t < 8; t++) {
    auto b = std::find(std::begin(tri), std::end(tri), flip(a[0], t));
    if (b == std::end(tri))
      continue;
    int i = b - tri;
    for (int j = 4; j >= 1; --j)
      i = i * 65 + flip(a[j], t);
    return table[2 * i + p.side];
  }
  throw std::runtime_error("orientation");
}
std::string sq(int n) { return {char('a' + n % 8), char('1' + n / 8)}; }
std::string uci(Move m) { return sq(m.from) + sq(m.to); }
std::string fen(Position p) {
  std::string out;
  for (int r = 7; r >= 0; r--) {
    int empty = 0;
    for (int c = 0; c < 8; c++) {
      auto pc = p.squares[8 * r + c];
      if (!pc) {
        empty++;
        continue;
      }
      if (empty)
        out += char('0' + empty);
      empty = 0;
      out += " PNBRQK  pnbrqk"[pc];
    }
    if (empty)
      out += char('0' + empty);
    if (r)
      out += '/';
  }
  return out + (p.side ? " b" : " w") + " - - 0 1";
}
std::map<std::string, std::pair<int, std::string>> entries;
void visit(Position p) {
  auto f = fen(p);
  auto rank = probe(p);
  if (!entries.emplace(f, std::make_pair(rank, "-")).second)
    return;
  bool enemy = false;
  for (auto pc : p.squares)
    if (pc && color(pc) != p.side)
      enemy = true;
  auto l = legal(p);
  if (!enemy || !l.count)
    return;
  for (int i = 0; i < l.count; i++) {
    auto m = l.items[i];
    auto c = play(p, m);
    int r = probe(c);
    if (rank > 0) {
      if (r >= 0 || -r + 1 != rank)
        continue;
      entries[f].second = uci(m);
      visit(c);
      return;
    }
    visit(c);
  }
  if (rank > 0)
    throw std::runtime_error("no winning action");
}
int main(int argc, char **argv) try {
  if (argc != 2)
    throw std::runtime_error("expected path to NBQKvQ.i16");
  std::ifstream in(argv[1], std::ios::binary);
  if (!in.read(reinterpret_cast<char *>(table.data()), count * 2) ||
      in.peek() != EOF)
    throw std::runtime_error("missing or wrong-sized NBQKvQ table");
  int roots[2] = {};
  for (int index = 0; index < count; index++) {
    if (table[index] != 0)
      continue;
    int num = index / 2;
    Placement a;
    for (int j = 1; j <= 4; j++) {
      a[j] = num % 65;
      num /= 65;
    }
    a[0] = tri[num];
    Position p{};
    p.side = index & 1;
    bool ok = true;
    for (int j = 0; j < 5; j++) {
      if (a[j] == 64 || p.squares[a[j]]) {
        ok = false;
        break;
      }
      p.squares[a[j]] = pieces[j];
    }
    if (!ok)
      continue;
    // Reflection in the a1-h8 diagonal also preserves a diagonal anchor.
    if (a[0] % 8 == a[0] / 8) {
      Placement t = a;
      for (int &v : t)
        v = flip(v, 4);
      if (t < a)
        continue;
    }
    ++roots[p.side];
    visit(p);
    if (!p.side) {
      p.side = 1;
      visit(p);
    }
  }
  if (roots[0] != 4 || roots[1] != 580)
    throw std::runtime_error("unexpected orbit counts");
  for (auto &[key, v] : entries)
    std::cout << key << " " << v.first << " " << v.second << "\n";
  return std::cout ? 0 : 1;
} catch (const std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
