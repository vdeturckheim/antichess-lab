// Matched, memory-resident reduction benchmark. All implementations
// produce the complete histogram and smallest original index per bin.
#define TEMPO_LIBRARY
#include "audit.cu"
#include <chrono>
#include <cstring>
#include <iomanip>
#include <omp.h>
template <bool Branchless>
void dynamic_cpu(const short2 *raw, U pairs, Histogram &out) {
#pragma omp parallel
  {
    U counts[bins + 1]{}, first[257];
    fill_n(first, 257, ~U(0));
#pragma omp for schedule(dynamic, 65536)
    for (U i = 0; i < pairs; ++i) {
      auto t = raw[i];
      int a = t.x, b = t.y;
      int x = (a > 0) - (a < 0), y = (b > 0) - (b < 0);
      counts[4 + 3 * x + y]++;
      if (Branchless || (x != 0 && x == y)) {
        int bin = (x < 0 ? 0 : 128) + min(abs(a), abs(b)) - 1;
        if (Branchless)
          bin = 256 + ((bin - 256) & -int(x * y > 0));
        ++counts[9 + bin];
        first[bin] = min(first[bin], 2 * i);
      }
    }
#pragma omp critical
    {
      for (int j = 0; j < bins; j++)
        out.counts[j] += counts[j];
      for (int j = 0; j < 256; j++)
        out.earliest[j] = min(out.earliest[j], first[j]);
    }
  }
}

__global__ void grouped(const short2 *raw, int size, U start,
                        Histogram *total) {
  __shared__ unsigned counts[bins], first[256];
  for (int i = threadIdx.x; i < bins; i += blockDim.x)
    counts[i] = 0;
  first[threadIdx.x] = ~0u;
  __syncthreads();
  for (unsigned i = blockIdx.x * blockDim.x + threadIdx.x; i < size;
       i += gridDim.x * blockDim.x) {
    short2 t = raw[i];
    int x = (t.x > 0) - (t.x < 0), y = (t.y > 0) - (t.y < 0);
    unsigned cat = 4 + 3 * x + y;
    unsigned lane = threadIdx.x & 31;
    unsigned same = __match_any_sync(__activemask(), cat);
    if (lane == __ffs(same) - 1)
      atomicAdd(&counts[cat], __popc(same));
    if (x == y && x) {
      int bin = (x < 0 ? 0 : 128) + min(abs(int(t.x)), abs(int(t.y))) - 1;
      unsigned peers = __match_any_sync(__activemask(), bin);
      if (lane == __ffs(peers) - 1) {
        atomicAdd(&counts[9 + bin], __popc(peers));
        atomicMin(&first[bin], i);
      }
    }
  }
  __syncthreads();
  for (int i = threadIdx.x; i < bins; i += blockDim.x)
    if (counts[i])
      atomicAdd(&total->counts[i], U(counts[i]));
  if (first[threadIdx.x] != ~0u)
    atomicMin(&total->earliest[threadIdx.x], start + 2 * first[threadIdx.x]);
}
template <int Lanes> void cpu(const short2 *raw, U pairs, Histogram &out) {
#pragma omp parallel
  {
    Histogram local[Lanes]{};
    for (auto &h : local)
      fill_n(h.earliest, 256, ~U(0));
#pragma omp for schedule(static)
    for (U i = 0; i < pairs; ++i) {
      auto t = raw[i];
      int x = (t.x > 0) - (t.x < 0), y = (t.y > 0) - (t.y < 0);
      auto &h = local[i & (Lanes - 1)];
      h.counts[4 + 3 * x + y]++;
      if (x != 0 && x == y) {
        int bin = (x < 0 ? 0 : 128) + min(abs(int(t.x)), abs(int(t.y))) - 1;
        h.counts[9 + bin]++;
        h.earliest[bin] = min(h.earliest[bin], 2 * i);
      }
    }
#pragma omp critical
    for (auto &h : local) {
      for (int j = 0; j < bins; j++)
        out.counts[j] += h.counts[j];
      for (int j = 0; j < 256; j++)
        out.earliest[j] = min(out.earliest[j], h.earliest[j]);
    }
  }
}
int main(int argc, char **argv) try {
  check(argc == 2);
  using Clock = chrono::steady_clock;
  Histogram *gpu;
  api(cudaMalloc(&gpu, sizeof(Histogram)));
  cout << "material,bytes,round,order,method,seconds,GB_per_s\n"
       << setprecision(9);
  for (int n : {4, 5, 6, 7}) {
    U pairs = 16 * choose(64, n);
    string name = string(n, 'N') + "vB";
    ifstream source(string(argv[1]) + "/" + name + ".i16", ios::binary);
    short2 *raw;
    api(cudaMallocManaged(&raw, 4 * pairs));
    check(source.read(reinterpret_cast<char *>(raw), 4 * pairs) &&
          source.peek() == EOF);
    Histogram reference{};
    for (int round = -1; round < 6; ++round)
      for (int order = 0; order < 6; ++order) {
        int method = (round + 1 + order) % 6;
        auto tick = Clock::now();
        Histogram out{};
        fill_n(out.earliest, 256, ~U(0));
        if (method == 0)
          cpu<1>(raw, pairs, out);
        else if (method == 2)
          cpu<4>(raw, pairs, out);
        else if (method == 4)
          dynamic_cpu<false>(raw, pairs, out);
        else if (method == 5)
          dynamic_cpu<true>(raw, pairs, out);
        else {
          api(cudaMemcpy(gpu, &out, sizeof out, cudaMemcpyHostToDevice));
          constexpr U cap = U(1) << 30;
          for (U start = 0; start < pairs; start += cap) {
            int count = min(cap, pairs - start);
            if (method == 1)
              census<<<4096, 256>>>(raw + start, count, 2 * start, gpu);
            else
              grouped<<<4096, 256>>>(raw + start, count, 2 * start, gpu);
            api(cudaGetLastError());
          }
          api(cudaMemcpy(&out, gpu, sizeof out, cudaMemcpyDeviceToHost));
        }
        double s = chrono::duration<double>(Clock::now() - tick).count();
        if (round == -1 && order == 0)
          reference = out;
        check(memcmp(&reference, &out, sizeof out) == 0);
        if (round >= 0)
          cout << name << "," << 4 * pairs << "," << round << "," << order
               << "," << array<const char *, 6>{"cpu",     "cuda",
                                                "cpu4",    "grouped",
                                                "dynamic", "branchless"}[method]
               << "," << s << "," << 4e-9 * pairs / s << endl;
      }
    api(cudaFree(raw));
  }
  api(cudaFree(gpu));
} catch (const exception &e) {
  cerr << e.what() << "\n";
  return 1;
}
