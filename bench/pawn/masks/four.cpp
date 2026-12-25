// The only black piece after promotion is the anchor. A pawn starting on
// a2..d2 gives triangle buckets 0..3 without any further orientation map.
// Enumerate all unordered positions of repeated pieces, smallest digit first.
#include <algorithm>
#include <array>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <vector>
using namespace std;
constexpr int stride = 65 * 65 * 65 * 65;
constexpr char types[] = "NBRQK";
struct Bin {
  long long count = 0;
  string fen;
};
string fen(const string &m, const array<int, 4> &a, int x) {
  char b[64]{};
  for (int j = 0; j < 4; j++)
    b[a[j]] = m[j];
  b[8 + x] = 'p';
  string text;
  for (int y = 7; y >= 0; y--) {
    int n = 0;
    for (int i = 0; i < 8; i++) {
      if (char c = b[y * 8 + i]) {
        if (n)
          text += char('0' + n);
        text += c;
        n = 0;
      } else
        n++;
    }
    if (n)
      text += char('0' + n);
    if (y)
      text += '/';
  }
  return text + " b - - 0 1";
}
int main(int argc, char **argv) try {
  if (argc != 3)
    throw runtime_error("four NBRK dir");
  string m = argv[1], dir = argv[2];
  if (m.size() != 4 || m.find_first_not_of(types) != string::npos)
    throw runtime_error("types");
  vector<short> t[5];
  for (int k = 0; k < 5; k++) {
    ifstream in(dir + "/" + m + "v" + types[k] + ".i16", ios::binary);
    in.exceptions(ios::badbit | ios::failbit);
    t[k].resize(8 * stride);
    in.read((char *)t[k].data(), 16 * stride);
  }
  array<Bin, 243> h{};
  array<int, 4> a;
  for (int x = 0; x < 4; x++) {
    auto visit = [&](auto &&self, int i, int index,
                     unsigned long long used) -> void {
      if (i < 0) {
        int v = 0;
        for (int k = 4; k >= 0; k--) {
          int r = t[k][index * 2];
          v = 3 * v + (r < 0 ? 2 : r == 0 ? 1 : 0);
        }
        auto &bin = h[v];
        if (!bin.count)
          bin.fen = fen(m, a, x);
        bin.count += 2;
        return;
      }
      int limit = i < 3 && m[i] == m[i + 1] ? a[i + 1] : 64;
      for (int s = 0; s < limit; s++)
        if (!(used >> s & 1)) {
          a[i] = s;
          self(self, i - 1, index * 65 + s, used | (1ULL << s));
        }
    };
    visit(visit, 3, x,
          1ULL << (8 + x) | 1ULL << x | 1ULL << (x + 1) |
              (x ? 1ULL << (x - 1) : 0));
  }
  long long total = 0;
  for (int k = 0; k < 243; k++)
    if (h[k].count) {
      string mask, wdl;
      int j = k;
      for (int i = 0; i < 5; i++, j /= 3) {
        wdl += "LDW"[j % 3];
        if (j % 3 == 2)
          mask += types[i];
      }
      cout << m << "," << (mask.empty() ? "-" : mask) << "," << wdl << ","
           << h[k].count << "," << h[k].fen << "\n";
      total += h[k].count;
    }
  long long expected = 2LL * 61 * 60 * 59 * 58 + 6LL * 60 * 59 * 58 * 57;
  for (int i = 1, same = 1; i < 4; i++)
    expected /= (m[i] == m[i - 1] ? ++same : same = 1);
  if (total != expected)
    throw runtime_error("census");
} catch (exception &e) {
  cerr << e.what() << "\n";
  return 1;
}
