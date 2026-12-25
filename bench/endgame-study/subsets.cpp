// Check every full Atlas 2 placement against a capture subset in a five-man
// table. Standalone CPU program. Derive the anchor by minimizing its square
// number over the eight transformations. Either diagonal orientation works.
#include <algorithm>
#include <array>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>
using Rank = int16_t;
constexpr int N = 22 * 65 * 65 * 65 * 65;
static const std::string symbols = "NBRQK";
int mapSquare[65][65], triangle[65];
void init() {
  const std::array<int, 11> anchors = {0, 1, 2, 3, 9, 10, 11, 18, 19, 27, 64};
  for (int a = 0; a <= 64; ++a) {
    int best = 65;
    for (int k = 0; k < 8; ++k) {
      auto transform = [k](int s) {
        if (s == 64)
          return 64;
        int x = s % 8, y = s / 8;
        if (k & 4)
          x = 7 - x;
        for (int j = 0; j < (k % 4); ++j) {
          int old = x;
          x = 7 - y;
          y = old;
        }
        return x + 8 * y;
      };
      int u = transform(a);
      if (u >= best)
        continue;
      best = u;
      for (int s = 0; s <= 64; ++s)
        mapSquare[a][s] = transform(s);
    }
    auto i = std::find(anchors.begin(), anchors.end(), best);
    if (i == anchors.end())
      throw std::runtime_error("bad anchor");
    triangle[a] = int(i - anchors.begin());
  }
}
std::vector<Rank> read(const std::string &dir, const std::string &name, int n) {
  std::vector<Rank> v(n);
  std::ifstream f(dir + "/" + name + ".i16", std::ios::binary);
  if (!f.read(reinterpret_cast<char *>(v.data()), n * sizeof(Rank)) ||
      f.peek() != EOF)
    throw std::runtime_error("missing table " + name);
  return v;
}
void audit(const std::string &name, const std::string &raw4,
           const std::string &raw5) {
  int men[5], m = 0, side = 0;
  for (char c : name) {
    if (c == 'v' && !side) {
      side = 8;
      continue;
    }
    auto kind = symbols.find(c);
    if (kind == std::string::npos || m >= 5)
      throw std::runtime_error("invalid class");
    men[m++] = int(kind) + side;
  }
  if (m != 5 || !side)
    throw std::runtime_error("expected five men");
  int anchor = 4;
  for (int i = 0; i < 5; ++i)
    if (std::count(men, men + 5, men[i]) == 1)
      anchor = i;
  std::swap(men[0], men[anchor]);
  std::sort(men + 1, men + 5);
  auto five = read(raw5, name, N);
  for (int gone = 0; gone < 5; ++gone) {
    if (gone > 0 && gone < 4 && men[gone] == men[gone + 1])
      continue;
    std::vector<int> w, b;
    for (int j = 0; j < 5; ++j)
      if (j != gone)
        (men[j] < 8 ? w : b).push_back(j);
    if (w.empty() || b.empty())
      continue;
    auto less = [&](int x, int y) { return (men[x] & 7) < (men[y] & 7); };
    std::stable_sort(w.begin(), w.end(), less);
    std::stable_sort(b.begin(), b.end(), less);
    bool swap = w.size() < b.size() ||
                (w.size() == b.size() &&
                 std::lexicographical_compare(b.begin(), b.end(), w.begin(),
                                              w.end(), less));
    if (swap)
      std::swap(w, b);
    std::string sub;
    for (int x : w)
      sub += symbols[men[x] & 7];
    sub += 'v';
    for (int x : b)
      sub += symbols[men[x] & 7];
    int slot[4] = {w[0], b[0], w[1], b.size() == 2 ? b[1] : w[2]};
    auto four = read(raw4, sub, 2 * 65 * 65 * 65 * 65);
    int64_t checked = 0, errors = 0, expected = 2 * 64 * 63 * 62 * 61;
    for (int j = 1; j < 4; ++j) {
      int count = 1;
      for (int k = 0; k < j; ++k)
        count += men[slot[k]] == men[slot[j]];
      expected /= count;
    }
#pragma omp parallel for reduction(+ : checked, errors)
    for (int p = 0; p < (1 << 24); ++p) {
      int a[5], key = 0;
      a[gone] = 64;
      bool valid = true;
      for (int j = 3; j >= 0; --j) {
        int s = (p >> (6 * j)) & 63;
        for (int k = j + 1; k < 4; ++k) {
          int other = a[slot[k]];
          if (s == other || (men[slot[j]] == men[slot[k]] && s > other))
            valid = false;
        }
        key = 65 * key + s;
        a[slot[j]] = s;
      }
      if (!valid)
        continue;
      for (int j = 1; j < 5; ++j) {
        a[j] = mapSquare[a[0]][a[j]];
        for (int k = j; k > 1 && men[k] == men[k - 1] && a[k] < a[k - 1]; --k)
          std::swap(a[k], a[k - 1]);
      }
      int ix = triangle[a[0]];
      for (int j = 4; j >= 1; --j)
        ix = 65 * ix + a[j];
      errors += four[2 * key] != five[2 * ix + swap];
      errors += four[2 * key + 1] != five[2 * ix + !swap];
      checked += 2;
    }
    if (errors || checked != expected)
      throw std::runtime_error("subset mismatch " + name + " " + sub);
    std::cout << name << "," << gone << "," << sub << "," << checked << "\n";
  }
}
int main(int argc, char **argv) try {
  if (argc < 4)
    throw std::runtime_error("usage: subsets RAW4 RAW5 CLASS...");
  init();
  std::cout << "material,removed_slot,atlas_class,rank_comparisons\n";
  for (int i = 3; i < argc; ++i)
    audit(argv[i], argv[1], argv[2]);
} catch (const std::exception &e) {
  std::cerr << e.what() << "\n";
  return 1;
}
