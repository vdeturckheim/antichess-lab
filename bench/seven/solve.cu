// Exact unclocked retrograde for n identical White pieces versus one Black.
// Keep no edge array. A predecessor is obtained by reversing a quiet move.
#include "../../src/board.hpp"
#include <algorithm>
#include <chrono>
#ifndef CPU_SEVEN
#include <cuda_runtime.h>
#endif
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <vector>
#ifndef PERF_ONLY
#include "verify.hpp"
#endif
namespace seven {
using namespace anti;
using U = unsigned;
#ifdef EIGHT_MAN
using Id = unsigned long long;
using Cell = short;
__device__ int change(Cell *p, int old, int next) {
  return short(atomicCAS(reinterpret_cast<unsigned short *>(p),
                         static_cast<unsigned short>(old),
                         static_cast<unsigned short>(next)));
}
__device__ int readCell(Cell *p) { return change(p, 0, 0); }
#else
using Id = unsigned;
using Cell = int;
__device__ int change(Cell *p, int old, int next) {
  return atomicCAS(p, old, next);
}
__device__ int readCell(Cell *p) { return atomicAdd(p, 0); }
#endif
using Clock = std::chrono::steady_clock;
__device__ U choose[8][65];
constexpr int bias = 256;
struct Layer {
  int n, white, black;
  U span;
  Cell *state;
  U *events, *next, *dirty;
  const Tables *rules;
  __device__ Bits decode(Id row, int &anchor) const {
    U index = row % span, bucket = row / span;
    anchor = (bucket / 4) * 8 + bucket % 4;
    Bits pieces = 0;
    int hi = 64;
    for (int k = n; k > 0; --k) {
      int x = k - 1;
      for (int step = 32; step; step >>= 1) {
        int t = x + step;
        if (t < hi && choose[k][t] <= index)
          x = t;
      }
      index -= choose[k][x];
      pieces |= bit(x);
      hi = x;
    }
    return pieces;
  }
  __device__ Id encode(Bits pieces, int anchor, int count, int turn) const {
    if (anchor & 4) {
      anchor ^= 7;
      pieces = __brevll(swapBytes(pieces));
    }
    if (anchor & 32) {
      anchor ^= 56;
      pieces = swapBytes(pieces);
    }
    Id index = Id(anchor / 8 * 4 + anchor % 8) * choose[count][64];
    for (int k = 1; pieces; pieces &= pieces - 1)
      index += choose[k++][low(pieces)];
    return index * 2 + turn;
  }
  __device__ static Bits swapBytes(Bits v) {
#ifdef CPU_SEVEN
    return __builtin_bswap64(v);
#else
    return (Bits(__byte_perm(U(v), 0, 0x0123)) << 32) |
           __byte_perm(U(v >> 32), 0, 0x0123);
#endif
  }
  __device__ Bits attacks(int type, int s, Bits occupied) const {
    if (type == Knight || type == King)
      return rules->attacks[type][s];
    Bits dst = 0;
    for (int d = type == Bishop; d < 8; d += type == Queen ? 1 : 2) {
      Bits ray = rules->ray[d][s], b = ray & occupied;
      if (b)
        ray ^= rules->ray[d][d < 4 ? low(b) : 63 - __clzll(b)];
      dst |= ray;
    }
    return dst;
  }
  __device__ void notify(Id parent, bool good, int rank) const {
    // Only positions with quiet legal moves have positive live counts.
    Cell *p = state + parent;
    int old = readCell(p);
    while (old > 0 && old < bias) {
      int fresh = good ? rank : old == 1 ? -rank : old - 1;
      int seen = change(p, old, fresh);
      if (seen == old) {
        if (good || old == 1)
          atomicOr(next + (parent >> 5), 1u << (parent & 31));
        return;
      }
      old = seen;
    }
  }
};
__device__ inline void seedAt(Layer g, const short *prev, Id i) {
  if (i >= Id(16) * g.span)
    return;
  int a;
  Bits w = g.decode(i, a), b = bit(a), occ = w | b;
  int x = 0, y = 0;
  if (!(w & b)) {
    for (Bits v = w; v; v &= v - 1) {
      Bits dest = g.attacks(g.white, low(v), occ);
      if (dest & b) {
        x = -bias - 2;
        break;
      }
      x += __popcll(dest & ~occ);
    }
    if (!x)
      x = bias + 1;
    Bits dest = g.attacks(g.black, a, occ), takes = dest & w;
    if (takes) {
      int best = 32767, worst = 0;
      bool draw = false;
      for (; takes; takes &= takes - 1) {
        int t = low(takes);
        int child = g.n == 1 ? 1 : prev[g.encode(w ^ bit(t), t, g.n - 1, 0)];
        if (child < 0)
          best = min(best, -child);
        else if (child == 0)
          draw = true;
        else
          worst = max(worst, child);
      }
      if (best < 32767)
        y = bias + best + 1;
      else if (!draw)
        y = -bias - worst - 1;
    } else {
      y = __popcll(dest);
      if (!y)
        y = bias + 1;
    }
  }
  g.state[2 * i] = x;
  g.state[2 * i + 1] = y;
  U events = (abs(x) > bias ? 1u : 0u) | (abs(y) > bias ? 2u : 0u);
#ifdef CPU_SEVEN
  g.events[i >> 4] |= events << ((i & 15) * 2);
#else
  if (events)
    atomicOr(g.events + (i >> 4), events << ((i & 15) * 2));
#endif
}
__device__ inline void propagateAt(Layer g, int depth, U word) {
  if (word >= g.span)
    return;
  U pending = g.events[word];
  if (!pending)
    return;
  g.events[word] = 0;
  U later = 0;
  bool work = false;
  while (pending) {
    U j = __ffs(pending) - 1;
    pending &= pending - 1;
    Id id = Id(word) * 32 + j;
    int result = readCell(g.state + id);
    if (abs(result) > depth) {
      later |= 1u << j;
      continue;
    }
    int anchor;
    Bits w = g.decode(id / 2, anchor), occ = w | bit(anchor);
    bool whiteMoved = id & 1;
    for (Bits group = whiteMoved ? w : bit(anchor); group; group &= group - 1) {
      int from = low(group);
      Bits destinations =
          g.attacks(whiteMoved ? g.white : g.black, from, occ) & ~occ;
      for (; destinations; destinations &= destinations - 1) {
        int to = low(destinations);
        Id p = whiteMoved ? g.encode(w ^ bit(from) ^ bit(to), anchor, g.n, 0)
                          : g.encode(w, to, g.n, 1);
        g.notify(p, result < 0, depth + 1);
      }
    }
    work = true;
  }
  if (later)
    atomicOr(g.next + word, later);
  if (work || later)
    atomicExch(g.dirty, 1u);
}
__device__ inline void packAt(Layer g, short *dst, Id id) {
  if (id >= Id(32) * g.span)
    return;
  int x = g.state[id];
  dst[id] = x > bias ? x - bias : x < -bias ? x + bias : 0;
}
#ifdef CPU_SEVEN
} // namespace seven
#else
__global__ void seed(Layer g, const short *prev) {
  seedAt(g, prev, Id(blockIdx.x) * blockDim.x + threadIdx.x);
}
__global__ void propagate(Layer g, int depth) {
  propagateAt(g, depth, blockIdx.x * blockDim.x + threadIdx.x);
}
__global__ void pack(Layer g, short *dst) {
  packAt(g, dst, Id(blockIdx.x) * blockDim.x + threadIdx.x);
}
void check(cudaError_t e) {
  if (e != cudaSuccess)
    throw std::runtime_error(cudaGetErrorString(e));
}
template <class T> T *alloc(size_t n) {
  T *p;
  check(cudaMalloc(&p, n * sizeof(T)));
  return p;
}
#if !defined(EIGHT_MAN) && !defined(SEVEN_LIBRARY)
void run(std::string pair, int maxN, std::string dir) {
  std::string types = "  NBRQK";
  if (pair.size() != 2 ||
      pair.find_first_not_of("NBRQK") != std::string::npos || maxN < 1 ||
      maxN > 6)
    throw std::runtime_error(
        "pair must be two letters from NBRQK and n in 1..6");
  U c[8][65]{};
  for (int i = 0; i <= 64; i++) {
    c[0][i] = 1;
    for (int k = 1; k <= 6 && k <= i; k++)
      c[k][i] = c[k][i - 1] + c[k - 1][i - 1];
  }
  check(cudaMemcpyToSymbol(choose, c, sizeof c));
  auto lookup = alloc<Tables>(1);
  check(cudaMemcpy(lookup, &tables, sizeof tables, cudaMemcpyHostToDevice));
  std::vector<short> prev;
  short *prior = nullptr;
  for (int n = 1; n <= maxN; n++) {
    std::string name = std::string(n, pair[0]) + "v" + pair[1];
    U span = c[n][64], size = 32 * span;
    size_t avail, total;
    check(cudaMemGetInfo(&avail, &total));
    // On unified-memory Linux cudaMemGetInfo can exclude reclaimable
    // file cache. Check MemAvailable for integrated devices.
    cudaDeviceProp dev{};
    int device;
    check(cudaGetDevice(&device));
    check(cudaGetDeviceProperties(&dev, device));
    if (dev.integrated) {
      std::ifstream mem("/proc/meminfo");
      std::string label;
      while (mem >> label) {
        if (label == "MemAvailable:") {
          size_t kib;
          if (mem >> kib)
            avail = kib * 1024;
          break;
        }
        std::getline(mem, label);
      }
    }
    if (size_t(size) * 9 + (size_t(13) << 30) > avail)
      throw std::runtime_error("memory headroom bytes available " +
                               std::to_string(avail));
    std::vector<short> ranks(size);
    auto t = Clock::now();
    Layer g{n,
            int(types.find(pair[0])),
            int(types.find(pair[1])),
            span,
            alloc<int>(size),
            alloc<U>(span),
            alloc<U>(span),
            alloc<U>(1),
            lookup};
    check(cudaMemset(g.events, 0, 4ull * span));
    check(cudaMemset(g.next, 0, 4ull * span));
    seed<<<(size / 2 + 255) / 256, 256>>>(g, prior);
    check(cudaGetLastError());
    U work = 1;
    int depth = bias;
    while (work) {
      if (++depth >= bias + 32767)
        throw std::runtime_error("depth");
      check(cudaMemset(g.dirty, 0, 4));
      propagate<<<(span + 255) / 256, 256>>>(g, depth);
      check(cudaGetLastError());
      check(cudaMemcpy(&work, g.dirty, 4, cudaMemcpyDeviceToHost));
      std::swap(g.events, g.next);
    }
    auto packed = alloc<short>(size);
    pack<<<(size + 255) / 256, 256>>>(g, packed);
    check(cudaGetLastError());
    check(cudaMemcpy(ranks.data(), packed, size_t(size) * 2,
                     cudaMemcpyDeviceToHost));
    auto solved = Clock::now();
    std::cerr << name << " rounds=" << depth - bias
              << " gpu_s=" << std::chrono::duration<double>(solved - t).count()
              << " " << std::flush;
    for (auto p : {(void *)g.state, (void *)g.events, (void *)g.next,
                   (void *)g.dirty, (void *)prior})
      if (p)
        check(cudaFree(p));
    prior = packed;
#ifndef PERF_ONLY
    verify7(n, g.white, g.black, ranks.data(), prev.data());
    std::cerr << "verify_s="
              << std::chrono::duration<double>(Clock::now() - solved).count()
              << " ";
#endif
    std::cerr << "entries=" << size << std::endl;
    std::ofstream file(dir + "/" + name + ".i16", std::ios::binary);
    file.exceptions(std::ios::failbit | std::ios::badbit);
    file.write(reinterpret_cast<const char *>(ranks.data()), size_t(size) * 2);
    file.close();
    prev.swap(ranks);
  }
  check(cudaFree(prior));
  check(cudaFree(lookup));
}
} // namespace seven
int main(int argc, char **argv) try {
  if (argc != 4)
    throw std::runtime_error("solve NK 6 dir");
  seven::run(argv[1], std::stoi(argv[2]), argv[3]);
} catch (const std::exception &e) {
  std::cerr << e.what() << std::endl;
  return 1;
}
#endif
#endif
