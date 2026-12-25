// GPU predecessor propagation. This path retains byte distances and
// atomically updates a packed four-byte word at a time.
constexpr int capacity = 1 << 24;
struct QueueGPU {
  int *count, *keys;
  unsigned *seen;
  __device__ void push(int id) const {
    int i = atomicAdd(count, 1);
    if (i < capacity)
      keys[i] = id;
  }
  __device__ bool claim(int id) const {
    unsigned m = 1u << (id & 31);
    return !(atomicOr(seen + (id >> 5), m) & m);
  }
};
__global__ void seed(const Ply *before, const Ply *after, QueueGPU out) {
  int id = int(blockIdx.x * blockDim.x + threadIdx.x);
  if (before[id] != after[id])
    out.push(id);
}
__device__ int normalize(int key, int t) {
  int id = gi[t] << 24;
#pragma unroll
  for (int j = 0; j < 4; ++j)
    id |= gt[t][(key >> (6 * j)) & 63] << (6 * j);
  return id;
}
__device__ void update(int key, const Ply *w, Ply *b, QueueGPU out) {
  if (!out.claim(key))
    return;
  int worst = 0;
  U targets = gm[3][ga[key >> 24]];
  while (targets) {
    int v = w[normalize(key, cut(targets))];
    if (!v)
      return;
    worst = max(worst, v + 2);
  }
  if (worst != b[key]) {
    b[key] = Ply(worst);
    out.push(key);
  }
}
__global__ void propagateToBlack(const int *in, int n, const Ply *w, Ply *b,
                                 QueueGPU out) {
  int i = int(blockIdx.x * blockDim.x + threadIdx.x);
  if (i >= n)
    return;
  int key = in[i];
  U white = one(key & 63) | one((key >> 6) & 63) | one((key >> 12) & 63) |
            one((key >> 18) & 63);
  U origins = gm[3][ga[key >> 24]] & ~white;
  while (origins) {
    int s = cut(origins);
    if (gm[3][s] & white)
      continue;
    int id = normalize(key, s);
    update(id, w, b, out);
    int a = ga[id >> 24];
    if (a % 8 == a / 8) {
      int mirror =
          (id & ~0xffffff) | ((id & 0x1c71c7) << 3) | ((id & 0xe38e38) >> 3);
      update(mirror, w, b, out);
    }
  }
}
__device__ bool takes(int key) {
  int a = key & 63, r = (key >> 6) & 63, q = (key >> 12) & 63,
      k = (key >> 18) & 63;
  U rook = gm[1][r] & ~(gb[r][a] | gb[r][q] | gb[r][k]);
  U queen = gm[2][q] & ~(gb[q][a] | gb[q][r] | gb[q][k]);
  return (gm[0][a] | rook | queen | gm[3][k]) & one(ga[key >> 24]);
}
__device__ void improve(int id, unsigned d, Ply *w, QueueGPU out) {
  unsigned *p = reinterpret_cast<unsigned *>(w) + (id >> 2);
  int shift = (id & 3) * 8;
  unsigned old = atomicAdd(p, 0u);
  for (;;) {
    unsigned v = (old >> shift) & 255u;
    if ((v && v <= d) || (!v && takes(id)))
      return;
    unsigned next = (old & ~(255u << shift)) | (d << shift);
    unsigned back = atomicCAS(p, old, next);
    if (old == back) {
      if (out.claim(id))
        out.push(id);
      return;
    }
    old = back;
  }
}
__global__ void propagateToWhite(const int *in, int n, Ply *w, const Ply *b,
                                 QueueGPU out) {
  int i = int(blockIdx.x * blockDim.x + threadIdx.x);
  if (i >= n)
    return;
  int key = in[i], a = key & 63, r = (key >> 6) & 63, q = (key >> 12) & 63,
      k = (key >> 18) & 63;
  U king = one(ga[key >> 24]);
  U occ = one(a) | one(r) | one(q) | one(k) | king;
  U options[] = {gm[0][a], gm[1][r] & ~(gb[r][a] | gb[r][q] | gb[r][k]),
                 gm[2][q] & ~(gb[q][r] | gb[q][a] | gb[q][k]), gm[3][k]};
  unsigned d = b[key];
#pragma unroll
  for (int j = 0; j < 4; ++j) {
    int base = key & ~(63 << (6 * j));
    U targets = options[j] & ~occ;
    while (targets)
      improve(base | (cut(targets) << (6 * j)), d, w, out);
  }
}
int sparseGPU(Ply *w, Ply *b, const Ply *before, int cutoff) {
  Buffer<int> count(1), q1(capacity), q2(capacity);
  Buffer<unsigned> seen(size5 / 32);
  auto read = [&]() {
    int n = 0;
    check(cudaGetLastError());
    check(cudaMemcpy(&n, count.p, sizeof(int), cudaMemcpyDeviceToHost));
    if (n > capacity)
      throw std::runtime_error("frontier exceeded capacity");
    return n;
  };
  auto reset = [&]() {
    check(cudaMemset(count.p, 0, sizeof(int)));
    check(cudaMemset(seen.p, 0, size5 / 8));
  };
  QueueGPU wq{count.p, q1.p, seen.p}, bq{count.p, q2.p, seen.p};
  reset();
  seed<<<size5 / 256, 256>>>(before, w, wq);
  int n = read();
  for (int i = cutoff; i < 60; ++i) {
    if (!n)
      return i;
    reset();
    propagateToBlack<<<(n + 255) / 256, 256>>>(q1.p, n, w, b, bq);
    n = read();
    if (!n)
      return i + 1;
    reset();
    propagateToWhite<<<(n + 255) / 256, 256>>>(q2.p, n, w, b, wq);
    n = read();
  }
  throw std::runtime_error("sparse GPU did not converge");
}
