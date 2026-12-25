// Reverse CSR construction and exact distance layers. Compile standalone.
#define main scan_main
#include "five.cu"
#undef main
#include <cstdlib>
#include <thrust/device_ptr.h>
#include <thrust/scan.h>
using Offset = unsigned long long;
struct Graph {
  // Two bitmaps distinguish the sign of each event and sort work by
  // state index without a global append queue.
  unsigned *mask = nullptr, *future = nullptr;
  int words = 0;
  Offset *end;
  int *edges, *remaining, *rank, *queued, *front, *back;
};
template <bool scatter>
__global__ void buildReverse(Five f, const Tables *tab, int count, Graph g) {
  int i = blockIdx.x * blockDim.x + threadIdx.x;
  if (i >= count)
    return;
  Board b{};
  if (!f.decode(i, b))
    return;
  MoveBuffer<108> moves;
  expand(b, *tab, moves);
  if (!scatter) {
    if (moves.count <= 0) {
      g.rank[i] = moves.count < 0 ? -1 : 1;
      if (g.mask) {
        atomicOr(g.mask + (i >> 5) + (moves.count < 0 ? g.words : 0),
                 1u << (i & 31));
        atomicExch(g.queued, 1);
      } else
        g.front[atomicAdd(g.queued, 1)] = i;
      return;
    }
    g.remaining[i] = moves.count;
  }
  for (int j = 0; j < moves.count; j++) {
    int dest = f.child(moves.moves[j], b.turn);
    auto k = atomicAdd(g.end + dest, 1ULL);
    if (scatter)
      g.edges[k] = i;
  }
}
__global__ void update(Graph g, int n, int depth) {
  int i = blockIdx.x * blockDim.x + threadIdx.x;
  if (i >= n)
    return;
  int child = g.front[i];
  bool winning = atomicAdd(g.rank + child, 0) > 0;
  auto begin = child ? g.end[child - 1] : 0;
  for (auto k = begin; k < g.end[child]; k++) {
    int parent = g.edges[k];
    // A loss needs every edge to have delivered a win. A winning
    // parent's counter stays positive because a losing edge never decrements.
    if (winning && atomicSub(&g.remaining[parent], 1) != 1)
      continue;
    if (atomicCAS(&g.rank[parent], 0, winning ? -depth : depth) == 0)
      g.back[atomicAdd(g.queued, 1)] = parent;
  }
}
__global__ void ordered(Graph g, int depth) {
  int word = blockIdx.x * blockDim.x + threadIdx.x;
  if (word >= 2 * g.words)
    return;
  unsigned bits = g.mask[word];
  if (!bits)
    return;
  g.mask[word] = 0;
  bool positive = word < g.words;
  int base = (positive ? word : word - g.words) * 32;
  bool changed = false;
  while (bits) {
    int child = base + __ffs(bits) - 1;
    bits &= bits - 1;
    auto last = g.end[child];
    for (Offset j = child ? g.end[child - 1] : 0; j < last; j++) {
      int parent = g.edges[j];
      if (positive && atomicSub(g.remaining + parent, 1) != 1)
        continue;
      if (atomicCAS(g.rank + parent, 0, positive ? -depth : depth))
        continue;
      atomicOr(g.future + (parent >> 5) + (positive ? g.words : 0),
               1u << (parent & 31));
      changed = true;
    }
  }
  if (changed)
    atomicExch(g.queued, 1);
}
__global__ void packRank(const int *r, Rank *out, int n) {
  int i = blockIdx.x * blockDim.x + threadIdx.x;
  if (i < n)
    out[i] = r[i];
}
template <class T> T *alloc(size_t n, bool zero = false) {
  T *p;
  check(cudaMalloc(&p, n * sizeof(T)));
  if (zero)
    check(cudaMemset(p, 0, n * sizeof(T)));
  return p;
}
int main(int argc, char **argv) try {
  if (argc != 2 && argc != 3)
    throw std::runtime_error("usage: graph MATERIAL [binary]");
  std::string name = argv[1];
  Five f = material(name);
  int size = 22;
  for (int i = 1; i < f.count; i++)
    size *= 65;
  std::vector<Rank> result(size);
  auto *lookup = alloc<Tables>(1);
  check(cudaMemcpy(lookup, &tables, sizeof(Tables), cudaMemcpyHostToDevice));
  auto start = Clock::now();
  Graph g{};
  g.end = alloc<Offset>(size + 1, true);
  g.rank = alloc<int>(size, true);
  g.remaining = alloc<int>(size);
  if (std::getenv("FIVE_MASK")) {
    g.words = (size + 31) / 32;
    g.mask = alloc<unsigned>(2 * g.words, true);
    g.future = alloc<unsigned>(2 * g.words, true);
  } else {
    g.front = alloc<int>(size);
    g.back = alloc<int>(size);
  }
  g.queued = alloc<int>(1, true);
  buildReverse<false><<<(size + 255) / 256, 256>>>(f, lookup, size, g);
  check(cudaGetLastError());
  auto p = thrust::device_pointer_cast(g.end);
  thrust::exclusive_scan(p, p + size + 1, p, Offset(0));
  Offset edges = 0;
  check(cudaMemcpy(&edges, g.end + size, sizeof edges, cudaMemcpyDeviceToHost));
  size_t free, total;
  check(cudaMemGetInfo(&free, &total));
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
          free = kib * 1024;
        break;
      }
      std::getline(mem, label);
    }
  }
  if (edges * 4 + size_t(size) * 2 + (size_t(12) << 30) > free)
    throw std::runtime_error("insufficient memory headroom");
  g.edges = alloc<int>(edges);
  buildReverse<true><<<(size + 255) / 256, 256>>>(f, lookup, size, g);
  check(cudaGetLastError());
  int n;
  check(cudaMemcpy(&n, g.queued, 4, cudaMemcpyDeviceToHost));
  int depth = 1;
  auto built = Clock::now();
  std::cerr << name << " edges=" << edges << " build_s="
            << std::chrono::duration<double>(built - start).count() << " "
            << std::flush;
  while (n) {
    if (++depth >= 32767)
      throw std::runtime_error("depth overflow");
    check(cudaMemset(g.queued, 0, 4));
    if (g.mask)
      ordered<<<(2 * g.words + 255) / 256, 256>>>(g, depth);
    else
      update<<<(n + 255) / 256, 256>>>(g, n, depth);
    check(cudaGetLastError());
    check(cudaMemcpy(&n, g.queued, 4, cudaMemcpyDeviceToHost));
    std::swap(g.front, g.back);
    std::swap(g.mask, g.future);
  }
  auto *packed = alloc<Rank>(size);
  packRank<<<(size + 255) / 256, 256>>>(g.rank, packed, size);
  check(cudaGetLastError());
  check(cudaMemcpy(result.data(), packed, result.size() * 2,
                   cudaMemcpyDeviceToHost));
  auto solved = Clock::now();
  std::cerr << "rounds=" << depth << " gpu_s="
            << std::chrono::duration<double>(solved - start).count() << " "
            << std::flush;
  verify(f, result, name);
  std::cerr << "cpu_verify_s="
            << std::chrono::duration<double>(Clock::now() - solved).count()
            << std::endl;
  if (argc == 3) {
    std::ofstream file(argv[2], std::ios::binary);
    file.write(reinterpret_cast<char *>(result.data()), size * 2);
    file.close();
    if (!file)
      throw std::runtime_error("write table");
  }
} catch (std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
