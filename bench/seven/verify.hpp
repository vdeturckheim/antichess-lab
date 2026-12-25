#pragma once
// Independent host Bellman checker for n identical white men versus one black.
// Generate legal destinations using square arrays. One placement of white men
// serves all sixteen black anchors. No GPU attack masks or retrograde code.
#include <algorithm>
#include <array>
#include <cstdint>
#include <iostream>
#include <stdexcept>
#include <string>

namespace verify7_detail {
#ifdef EIGHT_MAN
using U = std::uint64_t;
constexpr int maxWhite = 7;
#else
using U = std::uint32_t;
constexpr int maxWhite = 6;
#endif
// Within one anchor even 2*C(64,7) fits int. The capture key is at
// most 16*C(64,6)-1. Widen before multiplying the full-table anchor.
using Wide = std::uint64_t;
struct Ray {
  unsigned char size = 0, to[7]{};
};
struct Paths {
  Ray ray[64][8]{};
  explicit Paths(int type) {
    // Build a separate mailbox map in nearest-to-farthest order.
    const int x[] = {0, 1, 1, 1, 0, -1, -1, -1},
              y[] = {1, 1, 0, -1, -1, -1, 0, 1};
    const int nx[] = {1, 2, 2, 1, -1, -2, -2, -1},
              ny[] = {2, 1, -1, -2, -2, -1, 1, 2};
    for (int s = 0; s < 64; ++s)
      for (int d = 0; d < 8; ++d) {
        if ((type == 3 && !(d & 1)) || (type == 4 && (d & 1)))
          continue;
        int dx = type == 2 ? nx[d] : x[d], dy = type == 2 ? ny[d] : y[d];
        auto &r = ray[s][d];
        for (int a = s % 8 + dx, b = s / 8 + dy;
             unsigned(a) < 8 && unsigned(b) < 8; a += dx, b += dy) {
          r.to[r.size++] = 8 * b + a;
          if (type == 2 || type == 6)
            break;
        }
      }
  }
};
struct Index {
  int c[65][maxWhite + 1]{};
  int bucket[64], flip[64];
  Index() {
    for (int s = 0; s <= 64; ++s) {
      c[s][0] = 1;
      for (int k = 1; k <= std::min(maxWhite, s); ++k)
        c[s][k] = c[s - 1][k] + c[s - 1][k - 1];
    }
    for (int s = 0; s < 64; ++s) {
      int x = s % 8, y = s / 8;
      bucket[s] = std::min(x, 7 - x) + 4 * std::min(y, 7 - y);
      flip[s] = (x > 3) + 2 * (y > 3);
    }
  }
  template <int N> void unrank(int r, int (&a)[N]) const {
    int s = 63;
    for (int i = N; i > 0; --i) {
      while (c[s][i] > r)
        --s;
      a[i - 1] = s;
      r -= c[s--][i];
    }
  }
  template <int N> static void advance(int (&a)[N]) {
    int i = 0;
    while (i + 1 < N && a[i] + 1 == a[i + 1]) {
      a[i] = i;
      ++i;
    }
    ++a[i];
  }
  // Subtract the old digit and move the gap across the intervening
  // squares, adjusting only the digits whose order changes.
  template <int N> int moved(int r, const int (&a)[N], int i, int t) const {
    r -= c[a[i]][i + 1];
    while (i > 0 && a[i - 1] > t) {
      r += c[a[i - 1]][i + 1] - c[a[i - 1]][i];
      --i;
    }
    while (i + 1 < N && a[i + 1] < t) {
      r += c[a[i + 1]][i + 1] - c[a[i + 1]][i + 2];
      ++i;
    }
    return r + c[t][i + 1];
  }
  // Quiet black moves need at most four white ranks between them.
  // Captures have at most N distinct targets, one per victim.
  template <int N>
  int reflected(const int (&a)[N], int orientation, int skip) const {
    int b[N], len = 0;
    for (int i = 0; i < N; ++i)
      if (i != skip) {
        int x = a[i] % 8, y = a[i] / 8;
        int s =
            (orientation & 1 ? 7 - x : x) + 8 * (orientation & 2 ? 7 - y : y);
        int j = len++;
        while (j && b[j - 1] > s) {
          b[j] = b[j - 1];
          --j;
        }
        b[j] = s;
      }
    int rank = 0;
    for (int j = 0; j < len; ++j)
      rank += c[b[j]][j + 1];
    return rank;
  }
};
struct Children {
  int win = 0, loss = 0;
  bool draw = false;
  void add(int r) {
    if (r < 0) {
      if (!win || win < r)
        win = r;
    } else if (r == 0)
      draw = true;
    else
      loss = std::max(loss, r);
  }
  int result() const {
    // With no legal moves the mover wins immediately.
    return win ? 1 - win : draw ? 0 : loss ? -1 - loss : 1;
  }
};
struct Summary {
  Wide bins[2][3]{}, errors = 0;
  int peak[2] = {-1, -1}, badExpected = 0;
  U example[2] = {~U(0), ~U(0)}, bad = ~U(0);
  void mismatch(U id, int expected) {
    ++errors;
    if (id < bad) {
      bad = id;
      badExpected = expected;
    }
  }
  void record(U id, int v) {
    int side = id & 1;
    bins[side][1 + (v > 0) - (v < 0)] += 4;
    int d = v >= 0 ? v : -v;
    if (d > peak[side] || (d == peak[side] && id < example[side])) {
      peak[side] = d;
      example[side] = id;
    }
  }
  void merge(const Summary &other) {
    errors += other.errors;
    if (other.bad < bad) {
      bad = other.bad;
      badExpected = other.badExpected;
    }
    for (int side = 0; side < 2; ++side) {
      for (int j = 0; j < 3; ++j)
        bins[side][j] += other.bins[side][j];
      if (other.peak[side] > peak[side] ||
          (other.peak[side] == peak[side] &&
           other.example[side] < example[side])) {
        peak[side] = other.peak[side];
        example[side] = other.example[side];
      }
    }
  }
};
template <int N> void run(int w, int b, const short *ranks, const short *prev) {
  const Paths white(w), black(b);
  const Index idx;
  const int span = idx.c[64][N], smaller = idx.c[64][N - 1];
  Summary result;
  constexpr int block = 1024;
#pragma omp parallel
  {
    Summary local;
#pragma omp for schedule(dynamic, 1)
    for (int start = 0; start < span; start += block) {
      int a[N];
      idx.unrank(start, a);
      const int end = std::min(span, start + block);
      for (int pos = start; pos < end; ++pos, Index::advance(a)) {
        unsigned char occ[64]{}, attacked[64]{};
        for (int j = 0; j < N; ++j)
          occ[a[j]] = j + 1;
        int whiteOffsets[27 * N], moves = 0;
        // If a black anchor lies on any of these destinations, White
        // must take the last black man and loses in one ply. Otherwise
        // the anchor cannot block any white ray, so this list is exact.
        for (int j = 0; j < N; ++j)
          for (auto &ray : white.ray[a[j]])
            for (int k = 0; k < ray.size; ++k) {
              int s = ray.to[k];
              if (occ[s])
                break;
              attacked[s] = 1;
              whiteOffsets[moves++] = 2 * idx.moved(pos, a, j, s) + 1;
            }
        int rotated[4] = {pos, -1, -1, -1};
        int captures[N];
        for (int i = 0; i < N; ++i)
          captures[i] = -1;
        for (int anchor = 0; anchor < 16; ++anchor) {
          int s = anchor % 4 + 8 * (anchor / 4);
          U base = 2u * U(anchor) * span, id = base + 2u * U(pos);
          if (occ[s]) {
            if (ranks[id])
              local.mismatch(id, 0);
            if (ranks[id + 1])
              local.mismatch(id + 1, 0);
            continue;
          }
          int wr = -2;
          if (!attacked[s]) {
            Children kids;
            auto *row = ranks + base;
            for (int j = 0; j < moves; ++j)
              kids.add(row[whiteOffsets[j]]);
            wr = kids.result();
          }
          if (wr != ranks[id])
            local.mismatch(id, wr);
          local.record(id, wr);

          // Black has no friendly blockers. Keep only the first white
          // square of each ray when any capture exists.
          int to[27], nt = 0, victims[8], nv = 0;
          for (auto &ray : black.ray[s]) {
            for (int k = 0; k < ray.size; ++k) {
              int t = ray.to[k];
              if (occ[t]) {
                victims[nv++] = occ[t] - 1;
                break;
              }
              to[nt++] = t;
            }
          }
          Children kids;
          if (nv) {
            if constexpr (N == 1)
              kids.add(1);
            else
              for (int j = 0; j < nv; ++j) {
                int i = victims[j], target = a[i];
                int &key = captures[i];
                if (key < 0)
                  key = idx.bucket[target] * smaller +
                        idx.reflected(a, idx.flip[target], i);
                kids.add(prev[2u * U(key)]);
              }
          } else
            for (int j = 0; j < nt; ++j) {
              int t = to[j], orientation = idx.flip[t];
              int &r = rotated[orientation];
              if (r < 0)
                r = idx.reflected(a, orientation, -1);
              kids.add(ranks[2u * (U(idx.bucket[t]) * span + r)]);
            }
          int br = kids.result();
          if (br != ranks[id + 1])
            local.mismatch(id + 1, br);
          local.record(id + 1, br);
        }
      }
    }
#pragma omp critical(merge_seven_results)
    result.merge(local);
  }
  if (result.errors)
    throw std::runtime_error(
        "seven-man Bellman violations=" + std::to_string(result.errors) +
        " first_id=" + std::to_string(result.bad) +
        " expected=" + std::to_string(result.badExpected) +
        " got=" + std::to_string(ranks[result.bad]));
  const std::string letters = "  NBRQK";
  const std::string material = std::string(N, letters[w]) + "v" + letters[b];
  for (int turn = 0; turn < 2; ++turn) {
    const Wide *h = result.bins[turn];
    if (h[0] + h[1] + h[2] != 64ULL * idx.c[63][N])
      throw std::runtime_error("seven-man placement total");
    U id = result.example[turn];
    int anchor = (id / 2) / span;
    int a[N];
    idx.unrank((id / 2) % span, a);
    char board[64]{};
    board[anchor % 4 + 8 * (anchor / 4)] = letters[b] - 'A' + 'a';
    for (int s : a)
      board[s] = letters[w];
    std::string fen;
    for (int y = 7; y >= 0; --y) {
      int blanks = 0;
      for (int x = 0; x < 8; ++x) {
        int pc = board[8 * y + x];
        if (!pc) {
          ++blanks;
          continue;
        }
        if (blanks)
          fen += char('0' + blanks);
        blanks = 0;
        fen += char(pc);
      }
      if (blanks)
        fen += char('0' + blanks);
      if (y)
        fen += '/';
    }
    int value = ranks[id];
    std::cout << material << "," << (turn ? "b" : "w") << "," << h[2] << ","
              << h[1] << "," << h[0] << ","
              << std::max(0, result.peak[turn] - 1) << ","
              << (value > 0   ? "win"
                  : value < 0 ? "loss"
                              : "draw")
              << "," << fen << (turn ? " b" : " w") << " - - 0 1\n";
  }
}
} // namespace verify7_detail
inline void verify7(int n, int whiteType, int blackType, const short *ranks,
                    const short *prev) {
  if (whiteType < 2 || whiteType > 6 || blackType < 2 || blackType > 6 ||
      !ranks || (n > 1 && !prev))
    throw std::runtime_error("invalid verify7 arguments");
  switch (n) {
  case 1:
    return verify7_detail::run<1>(whiteType, blackType, ranks, prev);
  case 2:
    return verify7_detail::run<2>(whiteType, blackType, ranks, prev);
  case 3:
    return verify7_detail::run<3>(whiteType, blackType, ranks, prev);
  case 4:
    return verify7_detail::run<4>(whiteType, blackType, ranks, prev);
  case 5:
    return verify7_detail::run<5>(whiteType, blackType, ranks, prev);
  case 6:
    return verify7_detail::run<6>(whiteType, blackType, ranks, prev);
#ifdef EIGHT_MAN
  case 7:
    return verify7_detail::run<7>(whiteType, blackType, ranks, prev);
#endif
  default:
    throw std::runtime_error("invalid verify7 size");
  }
}
