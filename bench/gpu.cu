#include <cstdio>
#include <cstdlib>
#include <cuda_runtime.h>
#include <utility>
using U = unsigned;
using Bits = unsigned long long;
struct Masks {
  Bits attacks[5][65], allowed[65][65];
  U transform[8][65], best[65], digit[65];
};
struct Material {
  size_t kind[4], side[4];
  __device__ bool same(int a, int b) const {
    return kind[a] == kind[b] && side[a] == side[b];
  }
};
struct Node {
  U id, base, len;
};
struct Counts {
  U open, edges;
};
constexpr U N = 11 * 65 * 65 * 65 * 2;
__device__ __forceinline__ void order(U &a, U &b, bool same) {
  if (same) {
    U tmp = min(a, b);
    b = max(a, b);
    a = tmp;
  }
}
__device__ __forceinline__ U key(Material mat, const Masks *m, U a, U b, U c,
                                 U d, U t) {
  U sym = m->best[a];
  if (mat.same(0, 2) && m->transform[m->best[c]][c] < m->transform[sym][a]) {
    sym = m->best[c];
    U tmp = a;
    a = c;
    c = tmp;
  }
  if (mat.same(0, 3) && m->transform[m->best[d]][d] < m->transform[sym][a]) {
    sym = m->best[d];
    U tmp = a;
    a = d;
    d = tmp;
  }
  auto row = m->transform[sym];
  a = row[a];
  b = row[b];
  c = row[c];
  d = row[d];
  order(a, c, mat.same(0, 2));
  order(a, d, mat.same(0, 3));
  order(b, d, mat.same(1, 3));
  order(c, d, mat.same(2, 3));
  return 2 * (m->digit[a] + 11 * (b + 65 * (c + 65 * d))) + t;
}
// One contiguous reservation per warp, including lanes with no edges.
__device__ __forceinline__ U reserve(U count, U *cursor) {
  U lane = threadIdx.x % 32;
  U scan = count;
#pragma unroll
  for (int delta = 1; delta < 32; delta *= 2) {
    U v = __shfl_up_sync(~0u, scan, delta);
    if (lane >= delta)
      scan += v;
  }
  U start = 0;
  if (lane == 31)
    start = atomicAdd(cursor, scan);
  return __shfl_sync(~0u, start, 31) + scan - count;
}
__global__ void expand(Material mat, const Masks *__restrict__ m, int *r,
                       Node *open, U *edges, Counts *counts) {
  U id = blockIdx.x * blockDim.x + threadIdx.x;
  U k = id / 2, t = id & 1;
  constexpr U tri[11] = {0, 1, 2, 3, 9, 10, 11, 18, 19, 27, 64};
  U p[4] = {tri[k % 11], k / 11 % 65, k / 715 % 65, k / 46475 % 65};
  bool valid = id < N;
  Bits own = 0, enemy = 0;
#pragma unroll
  for (int i = 0; i < 4; ++i) {
    Bits sq = p[i] == 64 ? 0ull : 1ull << p[i];
    if (sq & (own | enemy))
      valid = false;
    if (mat.side[i] == t)
      own |= sq;
    else
      enemy |= sq;
#pragma unroll
    for (int j = 0; j < i; ++j)
      if (mat.same(i, j) && p[i] < p[j])
        valid = false;
  }
  valid = valid && (own || enemy);
  Bits targets[4] = {};
  bool capture = false;
  if (valid && own && enemy) {
#pragma unroll
    for (int i = 0; i < 4; ++i) {
      if (mat.side[i] != t)
        continue;
      const Bits *row = m->allowed[p[i]];
      targets[i] = m->attacks[mat.kind[i]][p[i]] & row[p[0]] & row[p[1]] &
                   row[p[2]] & row[p[3]];
      capture |= bool(targets[i] & enemy);
    }
  }
  U n = 0;
#pragma unroll
  for (int i = 0; i < 4; ++i) {
    targets[i] &= capture ? enemy : ~own;
    n += __popcll(targets[i]);
  }
  U base = reserve(n, &counts->edges);
  if (id < N)
    r[id] = valid && !n ? (enemy ? 1 : -1) : 0;
  if (!n)
    return;
  open[atomicAdd(&counts->open, 1)] = {id, base, n};
#pragma unroll
  for (int i = 0; i < 4; ++i) {
    for (Bits bits = targets[i]; bits; bits &= bits - 1) {
      U to = __ffsll(bits) - 1;
      U a = i == 0 ? to : (p[0] == to ? 64 : p[0]);
      U b = i == 1 ? to : (p[1] == to ? 64 : p[1]);
      U c = i == 2 ? to : (p[2] == to ? 64 : p[2]);
      U d = i == 3 ? to : (p[3] == to ? 64 : p[3]);
      edges[base++] = key(mat, m, a, b, c, d, 1 - t);
    }
  }
}
// Compact live nodes at the front and newly solved nodes at the back.
// Commit after all readers have finished, preserving exact distances.
__global__ void step(U size, const int *__restrict__ ranks,
                     const Node *__restrict__ in, Node *out, U *edges,
                     U *remaining) {
  U i = blockDim.x * blockIdx.x + threadIdx.x;
  if (i >= size)
    return;
  Node node = in[i];
  U *children = edges + node.base;
  U j = 0;
  bool win = false;
  while (j < node.len) {
    int v = ranks[children[j]];
    if (v < 0) {
      win = true;
      break;
    }
    if (v > 0) {
      --node.len;
      children[j] = children[node.len];
    } else
      ++j;
  }
  if (win || !node.len)
    out[N - 1 - atomicAdd(remaining + 1, 1)] = {node.id, U(win), 0};
  else
    out[atomicAdd(remaining, 1)] = node;
}
__global__ void commit(U solved, const Node *nodes, int *ranks, int depth) {
  U i = blockDim.x * blockIdx.x + threadIdx.x;
  if (i < solved) {
    Node n = nodes[N - 1 - i];
    ranks[n.id] = n.base ? depth : -depth;
  }
}
static void check(cudaError_t e) {
  if (e != cudaSuccess) {
    std::fprintf(stderr, "%s\n", cudaGetErrorString(e));
    std::abort();
  }
}
static Masks *masks;
static Node *a, *b;
static int *ranks;
static U *edges, *remaining;
static Counts *counts;
extern "C" void gpu_init(const Masks *m, size_t size) {
  if (size != N)
    std::abort();
  check(cudaMalloc(&masks, sizeof(Masks)));
  check(cudaMemcpy(masks, m, sizeof(Masks), cudaMemcpyHostToDevice));
  check(cudaMalloc(&a, sizeof(Node) * N));
  check(cudaMalloc(&b, sizeof(Node) * N));
  check(cudaMalloc(&ranks, sizeof(int) * N));
  // At most 27 destinations per piece, four pieces across each pair of turns.
  check(cudaMalloc(&edges, sizeof(U) * N * 54));
  check(cudaMalloc(&counts, sizeof(Counts)));
  check(cudaMalloc(&remaining, 2 * sizeof(U)));
}
extern "C" void gpu_solve(Material mat, int *out) {
  Counts start;
  check(cudaMemset(counts, 0, sizeof(Counts)));
  expand<<<(N + 127) / 128, 128>>>(mat, masks, ranks, a, edges, counts);
  check(cudaGetLastError());
  check(cudaMemcpy(&start, counts, sizeof(start), cudaMemcpyDeviceToHost));
  U size = start.open;
  for (int d = 2; size; ++d) {
    U n[2];
    check(cudaMemset(remaining, 0, sizeof(n)));
    step<<<(size + 255) / 256, 256>>>(size, ranks, a, b, edges, remaining);
    check(cudaGetLastError());
    check(cudaMemcpy(n, remaining, sizeof(n), cudaMemcpyDeviceToHost));
    if (n[0] + n[1] != size)
      std::abort();
    if (!n[1])
      break;
    commit<<<(n[1] + 255) / 256, 256>>>(n[1], b, ranks, d);
    check(cudaGetLastError());
    size = n[0];
    std::swap(a, b);
  }
  check(cudaMemcpy(out, ranks, N * sizeof(int), cudaMemcpyDeviceToHost));
}
