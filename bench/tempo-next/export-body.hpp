// Export a strategy DAG as sorted move indices, or a single principal line.
#define main old_five_main
#include "../five/five.cu"
#undef main
#include "../../src/fen.hpp"
#include <algorithm>
#include <unordered_set>
#include <zstd.h>
using namespace std;
using U = uint64_t;
Five layout;
vector<short> values;
unordered_set<U> known;
void must(bool ok) {
  if (!ok)
    throw runtime_error("invalid strategy");
}
U key(const Position &p) {
  U k = 2 + p.side;
  for (int i = 0; i < 64; i++)
    if (p.squares[i])
      k = (k << 10) | (U(p.squares[i]) << 6) | i;
  return k;
}
int rankOf(const Position &p) {
  auto f = layout;
  fill_n(f.sq, 5, 64);
  for (int i = 0; i < 64; ++i)
    if (p.squares[i]) {
      int j = 0;
      while (j < 5 && (f.men[j] != p.squares[i] || f.sq[j] != 64))
        ++j;
      must(j < 5);
      f.sq[j] = i;
    }
  int ix = refChild(f, Move{64, 64, 0}, 1 - p.side);
  return values.at(ix);
}
string uci(Move m) {
  return {char('a' + m.from % 8), char('1' + m.from / 8), char('a' + m.to % 8),
          char('1' + m.to / 8)};
}
void load(string folder, string name) {
  values.resize(22u * 65 * 65 * 65 * 65);
  string path = folder + "/" + name + ".i16";
  ifstream raw(path, ios::binary);
  if (raw)
    must(raw.read((char *)values.data(), values.size() * 2) &&
         raw.peek() == EOF);
  else {
    ifstream f(path + ".zst", ios::binary | ios::ate);
    must(bool(f));
    vector<char> buf(f.tellg());
    f.seekg(0);
    must(bool(f.read(buf.data(), buf.size())));
    must(ZSTD_decompress(values.data(), values.size() * 2, buf.data(),
                         buf.size()) == values.size() * 2);
  }
}
