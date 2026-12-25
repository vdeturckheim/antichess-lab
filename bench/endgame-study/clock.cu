// Exact finish-time cost of a 100-quiet-ply draw limit in pawnless antichess.
// Run the GPU from the published raw ranks, cross-check every layer on CPU.
// Usage: clock tables NBKvK ... > counts.csv
#include "../../src/board.hpp"
#include <algorithm>
#include <array>
#include <chrono>
#include <cstdlib>
#include <cuda_runtime.h>
#include <fstream>
#include <iostream>
#include <omp.h>
#include <stdexcept>
#include <string>
#include <vector>
using namespace anti;
using Clock = std::chrono::steady_clock;
using Rank = int16_t;
constexpr int N = 2 * 65 * 65 * 65 * 65;

// n is unsigned DTM+1, with zero for a draw.  'some' asks if the winner
// can guarantee success playing locally DTM-optimal moves, 'all' asks
// if *every* such policy succeeds, both against arbitrary legal defense.
struct Value {
  uint16_t n;
  uint8_t some, all;
  bool operator==(const Value &) const = default;
};
static_assert(sizeof(Value) == 4);
struct Class {
  int man[4];
  explicit Class(const std::string &name) {
    auto split = name.find('v');
    if (name.size() != 5 || (split != 2 && split != 3))
      throw std::runtime_error("expected XXvYY or XXXvY");
    const std::string letters = " PNBRQK";
    for (int i = 0; i < 4; ++i) {
      int j = split == 2 ? (i % 2) * 3 + i / 2
                         : (i == 1   ? 4
                            : i == 0 ? 0
                                     : i - 1);
      auto k = letters.find(name[j]);
      if (k < Knight || k > King)
        throw std::runtime_error("pawnless class required");
      man[i] = int(k) | (j > int(split) ? 8 : 0);
    }
  }
};
__device__ int childIndex(Class c, int sq[4], int side, Move m) {
  int t[4];
#pragma unroll
  for (int j = 0; j < 4; ++j) {
    t[j] = sq[j] == m.from ? m.to : sq[j];
#pragma unroll
    for (int k = 0; k < j; ++k) {
      if (c.man[k] == c.man[j] && t[k] > t[j]) {
        int a = t[k];
        t[k] = t[j];
        t[j] = a;
      }
    }
  }
  return (1 - side) + 2 * (t[0] + 65 * (t[1] + 65 * (t[2] + 65 * t[3])));
}
__global__ void layer(Class c, const Tables *lookup, const Rank *raw,
                      const Value *prev, Value *output, int remaining) {
  int id = blockDim.x * blockIdx.x + threadIdx.x;
  if (id >= N)
    return;
  int r = raw[id];
  output[id] = {};
  if (!r)
    return;
  Board b{};
  b.turn = id & 1;
  b.ep = -1;
  int ix = id >> 1, sq[4];
#pragma unroll
  for (int j = 0; j < 4; ++j) {
    int s = sq[j] = ix % 65;
    if (s == 64)
      return; // Only full material here.
    ix /= 65;
    b.side[color(c.man[j])] |= bit(s);
    b.pieces[kind(c.man[j])] |= bit(s);
  }
  // Every ply along a locally DTM-optimal strategy shortens the remaining
  // forced line, even when the defender plays a non-optimal reply.
  Value safe = {uint16_t(abs(r)), 1, 1};
  if (abs(r) <= remaining + 1) {
    output[id] = safe;
    return;
  }
  MoveBuffer<81> list;
  expand(b, *lookup, list);
  if (list.count <= 0 || (b.side[1 - b.turn] & bit(list.moves[0].to))) {
    output[id] = safe;
    return;
  }
  if (!remaining)
    return;
  bool won = r > 0, some = !won, all = true;
  int d = won ? 32767 : 0;
  for (int j = 0; j < list.count; ++j) {
    int child = childIndex(c, sq, b.turn, list.moves[j]);
    int v = raw[child];
    if (won && v >= 0)
      continue;
    Value z = prev[child];
    if (won) {
      if (z.n)
        d = min(d, int(z.n));
      if (-v + 1 == r) {
        some |= bool(z.some);
        all &= bool(z.all);
      }
    } else {
      if (!z.n)
        return; // The defender can force a draw.
      d = max(d, int(z.n));
      some &= bool(z.some);
      all &= bool(z.all);
    }
  }
  if (d != 32767)
    output[id] = {uint16_t(d + 1), uint8_t(some), uint8_t(all)};
}
void check(cudaError_t x) {
  if (x != cudaSuccess)
    throw std::runtime_error(cudaGetErrorString(x));
}
template <class T> struct Device {
  T *ptr;
  Device(size_t count) { check(cudaMalloc(&ptr, count * sizeof(T))); }
  ~Device() { cudaFree(ptr); }
};
double secs(Clock::time_point t) {
  return std::chrono::duration<double>(Clock::now() - t).count();
}

// Independent CPU checker. Unlike the GPU, this reconstructs a square array
// and re-encodes a child by scanning for the nth copy of each expected man.
bool decode(Class c, int id, Position &p) {
  int key = id / 2;
  p.side = id % 2;
  int last[16]{};
  for (int pc : c.man) {
    int s = key % 65;
    if (s == 64 || p.squares[s] || s < last[pc])
      return false;
    p.squares[s] = pc;
    last[pc] = s;
    key /= 65;
  }
  return true;
}
int indexOf(Class c, const Position &p) {
  int key = 0;
  for (int j = 3; j >= 0; --j) {
    int nth = 1;
    for (int k = 0; k < j; ++k)
      nth += c.man[j] == c.man[k];
    int s = 0;
    for (; s < 64; ++s)
      if (p.squares[s] == c.man[j] && --nth == 0)
        break;
    key = 65 * key + s;
  }
  return 2 * key + p.side;
}
std::string fen(Class c, int id, int h) {
  Position p{};
  if (!decode(c, id, p))
    throw std::runtime_error("invalid example");
  std::string s;
  for (int r = 7; r >= 0; --r) {
    int space = 0;
    for (int f = 0; f < 8; ++f) {
      int pc = p.squares[8 * r + f];
      if (!pc) {
        ++space;
        continue;
      }
      if (space)
        s += char('0' + space);
      space = 0;
      s += " PNBRQK  pnbrqk"[pc];
    }
    if (space)
      s += char('0' + space);
    if (r)
      s += '/';
  }
  return s + (p.side ? " b" : " w") + " - - " + std::to_string(h) + " 1";
}
// Cache the quiet subgraph only. Captures always return to a fresh clock
// with at most three men. Their exact Atlas distances are below the limit.
struct Row {
  int id, first, count;
};
struct Chunk {
  std::vector<Row> rows;
  std::vector<int> edges;
};
constexpr int chunkSize = 8192;
constexpr int chunks = (N + chunkSize - 1) / chunkSize;
void prepare(Class c, const std::vector<Rank> &raw, std::vector<Chunk> &graph) {
  int errors = 0;
#pragma omp parallel for schedule(dynamic, 1) reduction(+ : errors)
  for (int k = 0; k < chunks; ++k) {
    Chunk &g = graph[k];
    for (int i = k * chunkSize; i < std::min(N, (k + 1) * chunkSize); ++i) {
      Position p{};
      if (!decode(c, i, p)) {
        if (std::abs(raw[i]) > 48)
          ++errors;
        continue;
      }
      auto m = legal(p);
      bool quiet = m.count && !p.squares[m.items[0].to];
      int first = g.edges.size();
      int next = 0;
      bool draw = false;
      for (int j = 0; j < m.count; ++j) {
        int t = indexOf(c, play(p, m.items[j]));
        int a = raw[t];
        if (quiet && raw[i])
          g.edges.push_back(t);
        if (!a)
          draw = true;
        else if (a < 0)
          next = next >= 0 ? a : std::max(next, a);
        else if (next >= 0)
          next = std::max(next, a);
      }
      int expected = !m.count ? 1 : next < 0 ? 1 - next : draw ? 0 : -next - 1;
      if (raw[i] != expected)
        ++errors;
      if (raw[i])
        g.rows.push_back({i, first, int(g.edges.size()) - first});
    }
  }
  if (errors)
    throw std::runtime_error("unclocked Bellman mismatch or bad subset");
}
Value reference(const Row &row, const Chunk &g, const std::vector<Rank> &raw,
                const std::vector<Value> &prior, int t) {
  int d = raw[row.id];
  if (!row.count || std::abs(d) <= t + 1)
    return {uint16_t(std::abs(d)), 1, 1};
  if (!t)
    return {};
  int best = 0, worst = 0, opt = 0, reachable = 0, robust = 0;
  for (int j = row.first; j < row.first + row.count; ++j) {
    int e = g.edges[j];
    auto v = prior[e];
    if (d < 0) {
      if (!v.n)
        return {};
      worst = std::max(worst, int(v.n));
    } else {
      if (raw[e] < 0 && v.n && (!best || v.n < best))
        best = v.n;
      if (1 - raw[e] != d)
        continue;
    }
    ++opt;
    reachable += v.some;
    robust += v.all;
  }
  int len = d < 0 ? worst : best;
  if (!len)
    return {};
  return {uint16_t(len + 1), uint8_t(d < 0 ? reachable == opt : reachable > 0),
          uint8_t(robust == opt)};
}
struct Stats {
  int total = 0, flipped = 0, delayed = 0, switchMoves = 0, tie = 0,
      maxExtra = 0;
  int example = -1;
  void add(int id, int d, Value v) {
    ++total;
    if (!v.n) {
      ++flipped;
      return;
    }
    if (!v.some)
      ++switchMoves;
    else if (!v.all)
      ++tie;
    int extra = v.n - d;
    delayed += extra > 0;
    if (extra > maxExtra) {
      maxExtra = extra;
      example = id;
    }
  }
  void merge(const Stats &x) {
    total += x.total;
    flipped += x.flipped;
    delayed += x.delayed;
    switchMoves += x.switchMoves;
    tie += x.tie;
    if (x.maxExtra > maxExtra) {
      maxExtra = x.maxExtra;
      example = x.example;
    }
  }
};
using Summary = std::array<Stats, 4>;
void study(const std::string &dir, const std::string &name) {
  auto start = Clock::now();
  Class c(name);
  std::vector<Rank> raw(N);
  std::ifstream file(dir + "/" + name + ".i16", std::ios::binary);
  if (!file.read(reinterpret_cast<char *>(raw.data()), N * sizeof(Rank)) ||
      file.peek() != EOF)
    throw std::runtime_error("missing or truncated ranks for " + name);
  std::vector<Chunk> graph(chunks);
  std::vector<Value> prior(N), result(N);
  Device<Value> x(N), y(N);
  Device<Rank> ranks(N);
  Device<Tables> lookup(1);
  check(cudaMemcpy(ranks.ptr, raw.data(), sizeof(Rank) * N,
                   cudaMemcpyHostToDevice));
  check(
      cudaMemcpy(lookup.ptr, &tables, sizeof(Tables), cudaMemcpyHostToDevice));
  prepare(c, raw, graph);
  double prep = secs(start), kernel = 0, checker = 0;
  std::vector<Summary> counts(chunks);
  for (int t = 0; t <= 99; t++) {
    auto stamp = Clock::now();
    layer<<<(N + 255) / 256, 256>>>(c, lookup.ptr, ranks.ptr, x.ptr, y.ptr, t);
    check(cudaGetLastError());
    check(cudaMemcpy(result.data(), y.ptr, N * sizeof(Value),
                     cudaMemcpyDeviceToHost));
    std::swap(x.ptr, y.ptr);
    kernel += secs(stamp);
    stamp = Clock::now();
    int errors = 0;
#pragma omp parallel for schedule(dynamic, 1) reduction(+ : errors)
    for (int k = 0; k < chunks; ++k) {
      Summary s{};
      const auto &g = graph[k];
      for (auto &row : g.rows) {
        int i = row.id;
        Value got = result[i], want = reference(row, g, raw, prior, t);
        int d = std::abs(raw[i]);
        if (got != want || (got.n && got.n < d) || got.all > got.some ||
            (got.some && got.n != d) ||
            (t && prior[i].n && (!got.n || got.n > prior[i].n)))
          ++errors;
        s[(i & 1) * 2 + (raw[i] < 0)].add(i, d, got);
      }
      counts[k] = s;
    }
    if (errors)
      throw std::runtime_error("clock verification failed at layer " +
                               std::to_string(t) +
                               " mismatches=" + std::to_string(errors));
    result.swap(prior);
    Summary total{};
    for (auto &p : counts)
      for (int j = 0; j < 4; ++j)
        total[j].merge(p[j]);
    for (int i = 0; i < 4; ++i) {
      auto &s = total[i];
      std::cout << name << "," << (i >= 2 ? "b" : "w") << ","
                << ((i & 1) ? "loss" : "win") << "," << 99 - t << "," << s.total
                << "," << s.flipped << "," << s.delayed << "," << s.switchMoves
                << "," << s.tie << "," << s.maxExtra << ",";
      if (s.example >= 0)
        std::cout << fen(c, s.example, 99 - t);
      std::cout << "\n";
    }
    checker += secs(stamp);
  }
  std::cout.flush();
  std::cerr << name << " prepare_s=" << prep << " gpu_and_copy_s=" << kernel
            << " verify_s=" << checker << " total_s=" << secs(start) << "\n";
}
int main(int argc, char **argv) try {
  if (argc < 3)
    throw std::runtime_error("clock tables CLASS...");
  std::cout << "material,turn,unclocked,halfmove_clock,decisive,drawn,slower,"
               "must_deviate,tie_sensitive,max_extra_plies,example_fen\n";
  for (int i = 2; i < argc; ++i)
    study(argv[1], argv[i]);
} catch (const std::exception &e) {
  std::cerr << e.what() << "\n";
  return 1;
}
