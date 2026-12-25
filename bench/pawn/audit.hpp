#pragma once
// Forward mailbox verifier, using the independent colex helpers from
// verify.hpp. Also classify the promotion types that win (union over legal
// destinations).
namespace pawncheck {
using namespace verify7_detail;
using Idx = std::uint64_t;
struct Stats {
  Idx bins[2][3]{}, mask[2][32]{}, example[2][32]{}, bad = 0;
  int longest[2]{};
  void merge(const Stats &b) {
    bad += b.bad;
    for (int i = 0; i < 2; i++) {
      for (int j = 0; j < 3; j++)
        bins[i][j] += b.bins[i][j];
      longest[i] = std::max(longest[i], b.longest[i]);
      for (int m = 0; m < 32; m++) {
        mask[i][m] += b.mask[i][m];
        example[i][m] = std::max(example[i][m], b.example[i][m]);
      }
    }
  }
};
template <int N> void inspect(int pc, seven::Frontier f) {
  const Paths white(pc);
  const Index idx;
  int span = idx.c[64][N], prev = idx.c[64][N - 1];
  Stats all;
#pragma omp parallel
  {
    Stats local;
#pragma omp for schedule(dynamic, 512)
    for (int r = 0; r < span; r++) {
      int a[N], dest[N * 27], moves = 0;
      idx.unrank(r, a);
      unsigned char occ[64]{}, attacked[64]{};
      for (int j = 0; j < N; j++)
        occ[a[j]] = j + 1;
      for (int j = 0; j < N; j++)
        for (auto &ray : white.ray[a[j]])
          for (int k = 0; k < ray.size; k++) {
            int t = ray.to[k];
            if (occ[t])
              break;
            attacked[t] = 1;
            dest[moves++] = 2 * idx.moved(r, a, j, t) + 1;
          }
      for (int q = 0; q < 24; q++) {
        int s = 8 * (1 + q / 4) + q % 4;
        Idx base = 2ULL * span * q, id = base + 2ULL * r;
        if (occ[s]) {
          if (f.now[id] || f.now[id + 1])
            local.bad++;
          continue;
        }
        Children w, b;
        if (attacked[s])
          w.add(1);
        else
          for (int j = 0; j < moves; j++)
            w.add(f.now[base + dest[j]]);
        int wins = 0;
        bool take = false, moved = false;
        auto visit = [&](int t, bool captures) {
          moved = true;
          if (captures && N == 1) {
            b.add(1);
            return;
          }
          int nr = captures ? idx.reflected(a, t % 8 >= 4, occ[t] - 1) : r;
          int file = std::min(t % 8, 7 - t % 8);
          int width = captures ? prev : span;
          if (t < 8) {
            for (int k = 0; k < 5; k++) {
              int v =
                  (captures ? f.capture[k]
                            : f.promote[k])[2ULL * (Idx(file) * width + nr) /
                                            f.stride];
              b.add(v);
              if (v < 0)
                wins |= 1 << k;
            }
          } else {
            int bucket = (t / 8 - 1) * 4 + file;
            b.add(
                (captures ? f.prev : f.now)[2ULL * (Idx(bucket) * width + nr)]);
          }
        };
        for (int t : {s - 9, s - 7})
          if (t >= 0 && abs(t % 8 - s % 8) == 1 && occ[t]) {
            take = true;
            visit(t, true);
          }
        if (!take && !occ[s - 8]) {
          visit(s - 8, false);
          if (s / 8 == 6 && !occ[s - 16])
            visit(s - 16, false);
        }
        if (moved && s / 8 == 1) {
          local.mask[take][wins] += 2;
          local.example[take][wins] =
              std::max<Idx>(local.example[take][wins], id + 1);
        }
        int v[2] = {w.result(), b.result()};
        for (int side = 0; side < 2; side++) {
          int u = v[side];
          if (abs(u) > 16000 || u != f.now[id + side])
            local.bad++;
          local.bins[side][1 + (u > 0) - (u < 0)] += 2;
          local.longest[side] = std::max(local.longest[side], abs(u) - 1);
        }
      }
    }
#pragma omp critical
    all.merge(local);
  }
  if (all.bad)
    throw std::runtime_error("pawn mismatches " + std::to_string(all.bad));
  std::string letters = "  NBRQK", name = std::string(N, letters[pc]) + "vP";
  for (int i = 0; i < 2; i++) {
    auto h = all.bins[i];
    if (h[0] + h[1] + h[2] != 48ULL * idx.c[63][N])
      throw std::runtime_error("placement count");
    std::cout << name << "," << (i ? "b" : "w") << "," << h[2] << "," << h[1]
              << "," << h[0] << "," << all.longest[i] << "\n";
    for (int m = 0; m < 32; m++)
      if (all.mask[i][m]) {
        auto id = all.example[i][m];
        int a[N];
        idx.unrank((id / 2) % span, a);
        char board[64]{};
        for (int t : a)
          board[t] = letters[pc];
        board[8 + id / 2 / span] = 'p';
        std::string fen, types;
        for (int y = 7; y >= 0; y--) {
          int gap = 0;
          for (int x = 0; x < 8; x++) {
            char c = board[y * 8 + x];
            if (!c) {
              gap++;
              continue;
            }
            if (gap)
              fen += char('0' + gap);
            gap = 0;
            fen += c;
          }
          if (gap)
            fen += char('0' + gap);
          if (y)
            fen += '/';
        }
        for (int k = 0; k < 5; k++)
          if (m >> k & 1)
            types += letters[k + 2];
        std::cout << name << "," << (i ? "capture" : "push") << ","
                  << (types.empty() ? "-" : types) << "," << all.mask[i][m]
                  << "," << fen << " b - - 0 1\n";
      }
  }
}
} // namespace pawncheck
inline void audit(int n, int pc, seven::Frontier f) {
  using namespace pawncheck;
  switch (n) {
  case 1:
    return inspect<1>(pc, f);
  case 2:
    return inspect<2>(pc, f);
  case 3:
    return inspect<3>(pc, f);
  case 4:
    return inspect<4>(pc, f);
  case 5:
    return inspect<5>(pc, f);
  case 6:
    return inspect<6>(pc, f);
  case 7:
    return inspect<7>(pc, f);
  default:
    throw std::runtime_error("unsupported material");
  }
}
