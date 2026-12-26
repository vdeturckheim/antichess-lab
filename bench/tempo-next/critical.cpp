// Compact positions with possible WDL changes under a fresh 100-ply clock,
// and enumerate every placement at the paired-depth records.
#include "export-body.hpp"
#include <map>
#include <set>
struct __attribute__((packed)) Pair {
  unsigned char squares[5], factor;
  short w, b;
};
static_assert(sizeof(Pair) == 10);
int main(int argc, char **argv) try {
  must(argc == 6);
  string folder = argv[1], name = argv[2], dest = argv[3];
  int ll = stoi(argv[4]), ww = stoi(argv[5]);
  layout = material(name);
  init();
  load(folder, name);
  int copies = count(layout.men, layout.men + 5, layout.men[0]);
  ofstream batch(dest + "/" + name + ".bin", ios::binary);
  batch.exceptions(ios::badbit | ios::failbit);
  for (int i = 0; i < 5; ++i)
    batch.put(layout.men[i]);
  set<string> seen;
  for (int id = 0; id < 20 * 65 * 65 * 65 * 65; id += 2) {
    int a = values[id], b = values[id + 1];
    bool record =
        (a <= -ll - 1 && b <= -ll - 1) || (a >= ww + 1 && b >= ww + 1);
    bool high = abs(a) > 100 || abs(b) > 100;
    if (!record && !high)
      continue;
    Five f = layout;
    Board board{};
    if (!f.decode(id, board) || find(f.sq, f.sq + 5, 64) != f.sq + 5)
      continue;
    Pair v{};
    for (int i = 0; i < 5; ++i)
      v.squares[i] = f.sq[i];
    int k = f.sq[0];
    v.factor = (k % 8 == k / 8 ? 4 : 8) / copies;
    v.w = a;
    v.b = b;
    if (high)
      batch.write((char *)&v, sizeof v);
    if (!record)
      continue;
    string text = fen(f, id);
    set<string> orbit;
    for (int t = 0; t < 8; ++t) {
      string cells(64, 0);
      for (int i = 0; i < 5; ++i) {
        int s = f.sq[i];
        if (t & 1)
          s ^= 7;
        if (t & 2)
          s ^= 56;
        if (t & 4)
          s = s / 8 + s % 8 * 8;
        cells[s] = char(f.men[i]);
      }
      orbit.insert(cells);
    }
    if (!seen.insert(*orbit.begin()).second)
      continue;
    cout << name << "," << (a < 0 ? "LL" : "WW") << "," << id << ","
         << orbit.size() << "," << text.substr(0, text.find(' ')) << ","
         << abs(a) - 1 << "," << abs(b) - 1 << "\n";
  }
} catch (const exception &e) {
  cerr << e.what() << "\n";
  return 1;
}
