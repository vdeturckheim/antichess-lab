// Joint WDL and bottleneck depth for the two turns on identical boards.
#include "../../../src/fen.hpp"
#include <algorithm>
#include <array>
#include <bit>
#include <fstream>
#include <iostream>
#include <memory>
#include <omp.h>
#include <vector>
#include <zstd.h>
#if __has_include(<openssl/evp.h>)
#include <openssl/evp.h>
#else
extern "C" {
struct evp_md_ctx_st;
struct evp_md_st;
evp_md_ctx_st *EVP_MD_CTX_new();
void EVP_MD_CTX_free(evp_md_ctx_st *);
int EVP_DigestInit_ex(evp_md_ctx_st *, const evp_md_st *, void *);
int EVP_DigestUpdate(evp_md_ctx_st *, const void *, size_t);
int EVP_DigestFinal_ex(evp_md_ctx_st *, unsigned char *, unsigned int *);
const evp_md_st *EVP_sha256();
}
#endif
using namespace std;
using namespace anti;
using U = uint64_t;
string names = " PNBRQK";
U c[65][8];
unique_ptr<int8_t[]> ranks[8];
void check(bool b) {
  if (!b)
    throw runtime_error("failed invariant");
}
struct Record {
  U count = 0, ties = 0, first = ~U(0);
  int depth = -1;
  void add(U i, int d, U number = 1, U maxima = 1) {
    count += number;
    if (d > depth) {
      depth = d;
      ties = 0;
      first = i;
    }
    if (d == depth) {
      ties += maxima;
      first = min(first, i);
    }
  }
};
using Stats = array<Record, 9>;
int signum(int r) { return (r > 0) - (r < 0); }
void scan(string path, string name, int n, Stats &total) {
  U want = 32 * c[64][n], pos = 0;
  ranks[n].reset(new int8_t[want]);
  auto md = EVP_MD_CTX_new();
  check(md && EVP_DigestInit_ex(md, EVP_sha256(), nullptr) == 1);
  auto z = ZSTD_createDStream();
  check(z && !ZSTD_isError(ZSTD_initDStream(z)));
  ifstream in(path, ios::binary);
  check(in.good());
  vector<char> compressed(4 << 20);
  vector<int16_t> block(8 << 20);
  ZSTD_outBuffer out{block.data(), block.size() * 2, 0};
  size_t more = 1;
  auto drain = [&] {
    if (!out.pos)
      return;
    check(out.pos % 4 == 0 && pos + out.pos / 2 <= want);
    check(EVP_DigestUpdate(md, block.data(), out.pos) == 1);
    int end = int(out.pos / 2);
    int bad = 0;
#pragma omp parallel reduction(+ : bad)
    {
      Stats part{};
#pragma omp for schedule(static)
      for (int j = 0; j < end; j += 2) {
        int a = block[j], b = block[j + 1];
        if (abs(a) > 127 || abs(b) > 127)
          ++bad;
        ranks[n][pos + j] = a;
        ranks[n][pos + j + 1] = b;
        int cat = 4 + 3 * signum(a) + signum(b);
        part[cat].add(pos + j, min(abs(a), abs(b)) - 1);
      }
#pragma omp critical
      for (int k = 0; k < 9; ++k)
        if (part[k].count)
          total[k].add(part[k].first, part[k].depth, part[k].count,
                       part[k].ties);
    }
    check(!bad);
    pos += end;
    out.pos = 0;
  };
  while (in.read(compressed.data(), compressed.size()) || in.gcount()) {
    ZSTD_inBuffer from{compressed.data(), size_t(in.gcount()), 0};
    while (from.pos < from.size) {
      more = ZSTD_decompressStream(z, &out, &from);
      check(!ZSTD_isError(more));
      if (out.pos == out.size)
        drain();
    }
  }
  drain();
  check(!more && pos == want);
  ZSTD_freeDStream(z);
  unsigned char result[32];
  unsigned len;
  check(EVP_DigestFinal_ex(md, result, &len) == 1 && len == 32);
  EVP_MD_CTX_free(md);
  for (auto b : result)
    fprintf(stderr, "%02x", b);
  cerr << "  " << name << ".i16\n";
  auto &holes = total[4].count;
  check(holes >= 16 * c[63][n - 1]);
  holes -= 16 * c[63][n - 1];
}
int probe(const Position &p) {
  int black = -1, n = 0;
  U white = 0;
  for (int j = 0; j < 64; ++j)
    if (p.squares[j]) {
      if (color(p.squares[j]))
        black = j;
      else
        white |= 1ULL << j;
    }
  if (black < 0 || !white) {
    check((black < 0) == bool(p.side));
    return 1;
  }
  int flip = (black & 4 ? 7 : 0) ^ (black & 32 ? 56 : 0);
  black ^= flip;
  U ix = 0;
  for (int j = 0; j < 64; ++j)
    if (white >> (j ^ flip) & 1)
      ix += c[j][++n];
  return ranks[n][2 * (ix + c[64][n] * (black % 8 + 4 * (black / 8))) + p.side];
}
string fen(Position p) {
  string s;
  for (int y = 7; y >= 0; --y) {
    int gaps = 0;
    for (int x = 0; x < 8; x++) {
      int q = p.squares[8 * y + x];
      if (!q) {
        ++gaps;
        continue;
      }
      if (gaps)
        s += to_string(gaps);
      gaps = 0;
      s += color(q) ? char(tolower(names[kind(q)])) : names[kind(q)];
    }
    if (gaps)
      s += to_string(gaps);
    if (y)
      s += '/';
  }
  return s;
}
string line(Position p) {
  string s;
  int d = probe(p);
  while (d != 1) {
    check(d && d != -1);
    auto ms = legal(p);
    int best = 0;
    string pick;
    Position chosen;
    for (int j = 0; j < ms.count; ++j) {
      auto m = ms.items[j];
      auto child = play(p, m);
      int t = probe(child);
      if (d < 0) {
        check(t > 0);
        best = max(best, t);
      }
      if (d > 0 && t < 0)
        check(-t >= d - 1);
      if (t == (d > 0 ? 1 - d : -1 - d)) {
        string u = {char('a' + m.from % 8), char('1' + m.from / 8),
                    char('a' + m.to % 8), char('1' + m.to / 8)};
        if (pick.empty() || u < pick) {
          pick = u;
          chosen = child;
        }
      }
    }
    check(!pick.empty() && (d > 0 || best == -1 - d));
    if (!s.empty())
      s += ' ';
    s += pick;
    p = chosen;
    d = probe(p);
  }
  check(!legal(p).count);
  return s;
}
int main(int argc, char **argv) try {
  check(argc == 3);
  string root = argv[1], pair = argv[2];
  check(pair.size() == 2);
  for (int i = 0; i <= 64; ++i) {
    c[i][0] = 1;
    for (int j = 1; j <= min(7, i); ++j)
      c[i][j] = c[i - 1][j] + c[i - 1][j - 1];
  }
  for (int n = 1; n <= 7; ++n) {
    string name = string(n, pair[0]) + "v" + pair[1];
    Stats row{};
    scan(root + (n == 7 ? "/large/" : "/data/") + pair + "/" + name +
             ".i16.zst",
         name, n, row);
    cout << name;
    for (auto &r : row)
      cout << "," << 4 * r.count;
    cout << endl;
    for (int group : {0, 8}) {
      auto &r = row[group];
      if (!r.count)
        continue;
      U q = r.first / 2, b = q / c[64][n], off = q % c[64][n];
      Position p{};
      p.squares[b % 4 + 8 * (b / 4)] = 8 + names.find(pair[1]);
      int sq = 63;
      for (int j = n; j > 0; --j) {
        while (c[sq][j] > off)
          --sq;
        check(!p.squares[sq]);
        p.squares[sq] = names.find(pair[0]);
        off -= c[sq--][j];
      }
      check(!off);
      cout << name << "," << (group ? "WW" : "LL") << "," << r.depth << ","
           << 4 * r.ties << "," << r.first << "," << fen(p);
      for (p.side = 0; p.side < 2; ++p.side) {
        int value = probe(p);
        check(value == ranks[n][r.first + p.side]);
        cout << "," << abs(value) - 1 << "," << line(p);
      }
      cout << endl;
    }
  }
} catch (const exception &e) {
  cerr << e.what() << "\n";
  return 1;
}
