// Complete NRQKvK unclocked White-win proof. Both solvers compute
// min/max DTM for White wins. Zero means Black can avoid losing.
// The checker uses anti::legal and a separately coded index transform.
#define NRQ_LIBRARY
#include "../../src/antichess.hpp"
#include "peaks.cpp"
#include "sparse.hpp"
#include <cuda_runtime.h>
#include <omp.h>
using Clock = std::chrono::steady_clock;
double seconds(Clock::time_point t) {
  return std::chrono::duration<double>(Clock::now() - t).count();
}
void check(cudaError_t e) {
  if (e != cudaSuccess)
    throw std::runtime_error(cudaGetErrorString(e));
}
int cpu(Layer &w, Layer &b) {
  for (int i = 0; i < 60; ++i) {
#pragma omp parallel for schedule(dynamic, 16384)
    for (int key = 0; key < size5; ++key) {
      Board p(key);
      if (!p.valid() || (i && (mask[3][p.king] & p.occ)))
        continue;
      b[key] = p.black(w, !i);
    }
    int change = 0;
#pragma omp parallel for schedule(dynamic, 16384) reduction(| : change)
    for (int key = 0; key < size5; ++key) {
      Board p(key);
      if (!p.valid())
        continue;
      int v = p.white(key, b);
      change |= w[key] != v;
      w[key] = v;
    }
    if (!change)
      return i + 1;
  }
  throw std::runtime_error("CPU did not converge");
}
__constant__ int ga[10];
__device__ U gm[4][64], gb[64][64];
__device__ int gt[64][64], gi[64];
struct Inputs {
  const int16_t *rank[4];
};
__device__ __forceinline__ U one(int s) { return U(1) << s; }
__device__ __forceinline__ int cut(U &x) {
  int s = __ffsll(x) - 1;
  x &= x - 1;
  return s;
}
__device__ int capture(const int *x, U targets, const Inputs &f) {
  int worst = 0;
#pragma unroll
  for (int j = 0; j < 4; ++j)
    if (one(x[j]) & targets) {
      int a = x[j == 0 ? 1 : 0], b = x[j <= 1 ? 2 : 1], c = x[j <= 2 ? 3 : 2];
      int d = f.rank[j][2 * (a + 65 * (x[j] + 65 * (b + 65 * c)))];
      if (d <= 0)
        return 0;
      worst = max(worst, d + 1);
    }
  return worst;
}
__global__ void reply(const Ply *__restrict__ w, Ply *__restrict__ b, Inputs f,
                      bool first) {
  int key = int(blockIdx.x * blockDim.x + threadIdx.x);
  int s = ga[key >> 24];
  int x[] = {key & 63, (key >> 6) & 63, (key >> 12) & 63, (key >> 18) & 63};
  U occ = one(s) | one(x[0]) | one(x[1]) | one(x[2]) | one(x[3]);
  if (__popcll(occ) != 5)
    return;
  U targets = gm[3][s];
  if (targets & occ) {
    if (first)
      b[key] = Ply(capture(x, targets, f));
    return;
  }
  if (first)
    return;
  int worst = 0;
  while (targets) {
    int t = cut(targets);
    int idx = (gi[t] << 24) | (gt[t][x[3]] << 18) | (gt[t][x[2]] << 12) |
              (gt[t][x[1]] << 6) | gt[t][x[0]];
    int v = w[idx];
    if (!v) {
      worst = 0;
      break;
    }
    worst = max(worst, v + 2);
  }
  b[key] = Ply(worst);
}
__global__ void offer(Ply *__restrict__ w, const Ply *__restrict__ b,
                      int *dirty) {
  int key = int(blockIdx.x * blockDim.x + threadIdx.x);
  U king = one(ga[key >> 24]);
  int n = key & 63, r = (key >> 6) & 63, q = (key >> 12) & 63,
      k = (key >> 18) & 63;
  U occ = king | one(n) | one(r) | one(q) | one(k);
  int change = 0;
  if (__popcll(occ) == 5) {
    U options[] = {gm[0][n], gm[1][r] & ~(gb[r][n] | gb[r][q] | gb[r][k]),
                   gm[2][q] & ~(gb[q][n] | gb[q][r] | gb[q][k]), gm[3][k]};
    if (!(king & (options[0] | options[1] | options[2] | options[3]))) {
      int best = 255;
#pragma unroll
      for (int j = 0; j < 4; ++j) {
        int base = key & ~(63 << (j * 6));
        U m = options[j] & ~occ;
        while (m) {
          int v = b[base | (cut(m) << (j * 6))];
          best = min(best, v ? v : 255);
        }
      }
      if (best == 255)
        best = 0;
      change = w[key] != best;
      w[key] = Ply(best);
    }
  }
  if (__syncthreads_or(change) && threadIdx.x == 0)
    atomicExch(dirty, 1);
}
template <class T> struct Buffer {
  T *p;
  explicit Buffer(size_t n) { check(cudaMalloc(&p, n * sizeof(T))); }
  ~Buffer() { cudaFree(p); }
};
#include "sparse.cuh"
int gpu(Layer &w, Layer &b, int cutoff) {
  check(cudaMemcpyToSymbol(ga, anchor, sizeof(anchor)));
  check(cudaMemcpyToSymbol(gm, mask, sizeof(mask)));
  check(cudaMemcpyToSymbol(gb, beyond, sizeof(beyond)));
  check(cudaMemcpyToSymbol(gt, transform, sizeof(transform)));
  check(cudaMemcpyToSymbol(gi, triangle, sizeof(triangle)));
  Buffer<int16_t> ranks(4 * size4);
  Inputs data{};
  for (int j = 0; j < 4; ++j) {
    data.rank[j] = ranks.p + j * size4;
    check(cudaMemcpy(ranks.p + j * size4, four[j].data(), 2 * size4,
                     cudaMemcpyHostToDevice));
  }
  Buffer<Ply> white(size5), black(size5);
  Buffer<int> dirty(1);
  Buffer<Ply> before(cutoff ? size5 : 1);
  check(cudaMemset(white.p, 0, size5));
  check(cudaMemset(black.p, 0, size5));
  for (int i = 0; i < 60; ++i) {
    check(cudaMemset(dirty.p, 0, sizeof(int)));
    reply<<<size5 / 256, 256>>>(white.p, black.p, data, !i);
    check(cudaGetLastError());
    if (i + 1 == cutoff)
      check(cudaMemcpy(before.p, white.p, size5, cudaMemcpyDeviceToDevice));
    offer<<<size5 / 256, 256>>>(white.p, black.p, dirty.p);
    check(cudaGetLastError());
    int changed = 0;
    check(cudaMemcpy(&changed, dirty.p, sizeof(int), cudaMemcpyDeviceToHost));
    if (!changed || i + 1 == cutoff) {
      int rounds =
          changed ? sparseGPU(white.p, black.p, before.p, cutoff) : i + 1;
      check(cudaMemcpy(w.data(), white.p, size5, cudaMemcpyDeviceToHost));
      check(cudaMemcpy(b.data(), black.p, size5, cudaMemcpyDeviceToHost));
      return rounds;
    }
  }
  throw std::runtime_error("GPU did not converge");
}
// Check both turns independently. For a White move to a White-winning
// child the one-ply increment is already included in b[child]. For a
// Black move the value stored in b includes one additional ply.
void verify(const Layer &w, const Layer &b) {
  int errors = 0;
  U wins = 0, losses = 0, all = 0;
  int wm = 0, bm = 0;
#pragma omp parallel for schedule(dynamic, 8192)                               \
    reduction(+ : errors, wins, losses, all) reduction(max : wm, bm)
  for (int key = 0; key < size5; ++key) {
    const int men[] = {anti::Knight, anti::Rook, anti::Queen, anti::King};
    int squares[4], s = anchor[key >> 24];
    anti::Position p{};
    p.squares[s] = 8 | anti::King;
    bool valid = true;
    for (int j = 0; j < 4; ++j) {
      int loc = squares[j] = (key >> (j * 6)) & 63;
      if (p.squares[loc])
        valid = false;
      p.squares[loc] = men[j];
    }
    if (!valid) {
      errors += w[key] != 0 || b[key] != 0;
      continue;
    }
    auto ml = anti::legal(p);
    int v = 1000;
    for (int i = 0; i < ml.count; ++i) {
      auto m = ml.items[i];
      if (p.squares[m.to])
        continue;
      int j = p.squares[m.from] == anti::Knight ? 0 : p.squares[m.from] - 3;
      int id = key + (int(m.to) - int(m.from)) * (1 << (6 * j));
      if (b[id])
        v = std::min(v, int(b[id]));
    }
    if (v == 1000)
      v = 0;
    errors += !ml.count || v != w[key];
    p.side = 1;
    auto black = anti::legal(p);
    int worst = 0;
    for (int i = 0; i < black.count; ++i) {
      int t = black.items[i].to;
      int child = 0;
      if (p.squares[t]) {
        auto q = anti::play(p, black.items[i]);
        int loc[7] = {};
        for (int h = 0; h < 64; ++h)
          if (q.squares[h] && q.squares[h] < 8)
            loc[q.squares[h]] = h;
        int missing = 0, idx = 0;
        for (int j = 3; j >= 0; --j) {
          if (squares[j] == t) {
            missing = j;
            continue;
          }
          idx = idx * 65 + loc[men[j]];
        }
        idx = (idx / 65 * 65 + t) * 65 + idx % 65;
        int r = four[missing][2 * idx];
        if (r > 0)
          child = r + 1;
      } else {
        int flip = (t & 4 ? 7 : 0) ^ (t & 32 ? 56 : 0);
        int a = t ^ flip;
        bool transpose = a / 8 > a % 8;
        auto norm = [=](int h) {
          h ^= flip;
          return transpose ? 8 * (h % 8) + h / 8 : h;
        };
        int y = norm(t) / 8, x = norm(t) % 8;
        int idx = x + y * (7 - y) / 2;
        for (int j = 3; j >= 0; --j)
          idx = idx * 64 + norm(squares[j]);
        if (w[idx])
          child = w[idx] + 2;
      }
      if (!child) {
        worst = 0;
        break;
      }
      worst = std::max(worst, child);
    }
    errors += !black.count || worst != b[key];
    if (s % 8 == s / 8) {
      int other = key >> 24;
      for (int j = 3; j >= 0; --j)
        other = other * 64 + 8 * (squares[j] % 8) + squares[j] / 8;
      errors += w[other] != w[key] || b[other] != b[key];
    }
    int weight = s / 8 == s % 8 ? 4 : 8;
    all += weight;
    if (v)
      wins += weight;
    if (worst)
      losses += weight;
    wm = std::max(wm, v);
    bm = std::max(bm, worst - 1);
  }
  if (errors || wins != 312083784 || losses != 130435240 || all != 914941440 ||
      wm != 114 || bm != 113)
    throw std::runtime_error("verification errors=" + std::to_string(errors) +
                             " wins=" + std::to_string(wins) +
                             " losses=" + std::to_string(losses) +
                             " all=" + std::to_string(all));
}
#include "fast.hpp"
int main(int argc, char **argv) try {
  if (argc != 3 && argc != 4)
    throw std::runtime_error(
        "usage: race FOUR_TABLES GC [dense_rounds_before_switch]");
  int cutoff = argc == 4 ? std::stoi(argv[3]) : 0;
  if (cutoff < 0 || cutoff > 60)
    throw std::runtime_error("invalid cutoff");
  init(argv[1]);
  std::cout << "solver,threads,rounds,solve_s,check_s,verified_s\n";
  for (char mode : std::string(argv[2])) {
    bool fast = mode == 'c' || mode == 'g';
    if (fast)
      mode = mode == 'g' ? 'G' : 'C';
    if (mode != 'C' && mode != 'G')
      throw std::runtime_error("expected string of C, G, c and g");
    auto t = Clock::now();
    Layer w(size5), b(size5);
    int rounds = mode == 'C' ? (cutoff ? sparseCPU(w, b, cutoff) : cpu(w, b))
                             : gpu(w, b, cutoff);
    auto solved = seconds(t);
    if (fast)
      audit::verifyFast(w, b);
    else
      verify(w, b);
    auto elapsed = seconds(t);
    std::cout << (mode == 'C' ? "CPU" : "CUDA") << "," << omp_get_max_threads()
              << "," << rounds << "," << solved << "," << elapsed - solved
              << "," << elapsed << std::endl;
  }
} catch (const std::exception &e) {
  std::cerr << e.what() << "\n";
  return 1;
}
