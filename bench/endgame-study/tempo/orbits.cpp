// Generate one representative of every D4 orbit attaining a specified
// pair of depths. Only a single signed material table is needed here.
#include "../../../src/fen.hpp"
#include <algorithm>
#include <bit>
#include <fcntl.h>
#include <iostream>
#include <map>
#include <set>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>
using namespace std;
using namespace anti;
using U = uint64_t;
void check(bool x) {
  if (!x)
    throw runtime_error("invalid orbit");
}
string types = " PNBRQK";
U c[65][8]{};
string fen(const Position &p) {
  string s;
  for (int y = 7; y >= 0; --y) {
    int gap = 0;
    for (int x = 0; x < 8; ++x) {
      int q = p.squares[8 * y + x];
      if (!q) {
        ++gap;
        continue;
      }
      if (gap)
        s += to_string(gap);
      gap = 0;
      s += color(q) ? char(tolower(types[kind(q)])) : types[kind(q)];
    }
    if (gap)
      s += to_string(gap);
    if (y)
      s += '/';
  }
  return s;
}
U indexOf(Position p) {
  int k = 0;
  while (k < 64 && !color(p.squares[k]))
    ++k;
  check(k < 64);
  int flip = (k % 8 < 4 ? 0 : 7) ^ (k < 32 ? 0 : 56);
  k ^= flip;
  int n = 0;
  U index = 0;
  for (int i = 0; i < 64; ++i) {
    auto pc = p.squares[i ^ flip];
    if (pc && !color(pc))
      index += c[i][++n];
  }
  return 2 * (index + (k % 8 + 4 * (k / 8)) * c[64][n]);
}
int main(int argc, char **argv) try {
  check(argc == 5);
  string name = argv[2];
  int n = name.size() - 2;
  int ll = stoi(argv[3]), ww = stoi(argv[4]);
  check(n >= 1 && n <= 7 && ll > 0 && ww > 0);
  for (int i = 0; i <= 64; ++i) {
    c[i][0] = 1;
    for (int j = 1; j <= min(i, 7); ++j)
      c[i][j] = c[i - 1][j - 1] + c[i - 1][j];
  }
  U span = c[64][n];
  int fd = open(argv[1], O_RDONLY);
  struct stat st;
  check(fd >= 0 && !fstat(fd, &st) && U(st.st_size) == 64 * span);
  auto t = static_cast<const int16_t *>(
      mmap(nullptr, 64 * span, PROT_READ, MAP_PRIVATE, fd, 0));
  close(fd);
  check(t != MAP_FAILED);
  set<U> seen;
  for (U id = 0; id < 32 * span; id += 2) {
    int w = t[id], b = t[id + 1];
    if (!(w <= -1 - ll && b <= -1 - ll) && !(w >= 1 + ww && b >= 1 + ww))
      continue;
    check(min(abs(w), abs(b)) - 1 == (w < 0 ? ll : ww));
    if (seen.contains(id))
      continue;
    U off = id / 2 % span, bucket = id / 2 / span;
    Position p;
    p.squares[bucket % 4 + 8 * (bucket / 4)] = types.find(name.back()) + 8;
    int s = 63;
    for (int j = n; j > 0; --j) {
      while (c[s][j] > off)
        --s;
      check(!p.squares[s]);
      p.squares[s] = types.find(name[0]);
      off -= c[s--][j];
    }
    check(off == 0 && indexOf(p) == id);
    set<string> orbit;
    set<U> represented;
    for (int k = 0; k < 8; ++k) {
      Position q;
      for (int i = 0; i < 64; ++i) {
        int j = (k & 4) ? i % 8 * 8 + i / 8 : i;
        j ^= (k & 1 ? 7 : 0) ^ (k & 2 ? 56 : 0);
        q.squares[j] = p.squares[i];
      }
      U ix = indexOf(q);
      check(t[ix] == w && t[ix + 1] == b && ix >= id);
      represented.insert(ix);
      orbit.insert(fen(q));
    }
    check(4 * represented.size() == orbit.size());
    for (U u : represented)
      check(seen.insert(u).second);
    cout << name << "," << (w < 0 ? "LL" : "WW") << "," << id << ","
         << orbit.size() << "," << fen(p) << "," << abs(w) - 1 << ","
         << abs(b) - 1;
    for (int side : {0, 1}) {
      p.side = side;
      auto ml = legal(p);
      check(ml.count);
      cout << "," << ml.count << "," << int(p.squares[ml.items[0].to] != 0);
    }
    cout << endl;
  }
} catch (const exception &e) {
  cerr << e.what() << "\n";
  return 1;
}
