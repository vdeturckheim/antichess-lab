// Pair turns in every complete five-man placement. CPU enumeration by
// legal square tuples and CUDA reduction over the packed signed stream.
#define main original_five_main
#include "../five/five.cu"
#undef main
#include <array>
#include <cstdio>
#include <omp.h>
#include <zstd.h>
using namespace std;
extern "C" unsigned char *SHA256(const unsigned char *, size_t,
                                 unsigned char *);
using U = unsigned;
constexpr U stride = 65 * 65 * 65 * 65, bytes = 44 * stride;
struct Tally {
  U count[521], first[512];
};
__global__ void reduceTurns(const short2 *ranks, Tally *total) {
  __shared__ U hist[521], first[512];
  for (U i = threadIdx.x; i < 521; i += blockDim.x)
    hist[i] = 0;
  for (U i = threadIdx.x; i < 512; i += blockDim.x)
    first[i] = ~0u;
  __syncthreads();
  for (U i = blockIdx.x * blockDim.x + threadIdx.x; i < 10 * stride;
       i += gridDim.x * blockDim.x) {
    short2 x = ranks[i];
    if (!(x.x | x.y))
      continue;
    U j = i;
    bool valid = true;
    for (int k = 0; k < 4; k++) {
      valid &= j % 65 != 64;
      j /= 65;
    }
    if (!valid)
      continue;
    U weight = (j == 0 || j == 4 || j == 7 || j == 9) ? 4 : 8;
    int a = x.x < 0 ? 0 : x.x == 0 ? 1 : 2, b = x.y < 0 ? 0 : x.y == 0 ? 1 : 2;
    atomicAdd(hist + 3 * a + b, weight);
    if (a == b) {
      U d = (a == 0 ? -max(int(x.x), int(x.y)) : min(int(x.x), int(x.y))) - 1;
      if (d >= 256)
        continue;
      U bucket = d + (a ? 256 : 0);
      atomicAdd(hist + 9 + bucket, weight);
      atomicMin(first + bucket, 2 * i);
    }
  }
  __syncthreads();
  for (U i = threadIdx.x; i < 521; i += blockDim.x)
    if (hist[i])
      atomicAdd(total->count + i, hist[i]);
  for (U i = threadIdx.x; i < 512; i += blockDim.x)
    if (first[i] != ~0u)
      atomicMin(total->first + i, first[i]);
}
void must(bool ok) {
  if (!ok)
    throw runtime_error("failed validation");
}
void cpu(const Five &f, const short *ranks, Tally &t) {
  for (int r = 0, bucket = 0; r < 4; ++r)
    for (int file = r; file < 4; ++file, ++bucket) {
      int k = 8 * r + file;
      U weight = r == file ? 4 : 8;
      for (int d = 0; d < 64; ++d)
        if (d != k)
          for (int c = 0; c < (f.men[3] == f.men[4] ? d : 64); ++c)
            if (c != d && c != k)
              for (int b = 0; b < (f.men[2] == f.men[3] ? c : 64); ++b)
                if (b != c && b != d && b != k) {
                  U row = 2 * 65 * (b + 65 * (c + 65 * (d + 65 * bucket)));
                  for (int a = 0; a < (f.men[1] == f.men[2] ? b : 64); ++a) {
                    if (a == b || a == c || a == d || a == k)
                      continue;
                    U id = row + 2 * a;
                    int v = ranks[id], w = ranks[id + 1];
                    int x = (v > 0) - (v < 0), y = (w > 0) - (w < 0);
                    t.count[4 + 3 * x + y] += weight;
                    if (x != 0 && x == y) {
                      U bin = (v > 0 ? 256 : 0) + min(abs(v), abs(w)) - 1;
                      must(bin < 512);
                      t.count[9 + bin] += weight;
                      t.first[bin] = min(t.first[bin], id);
                    }
                  }
                }
    }
}
string readRanks(string path, short *ranks) {
  ifstream raw(path, ios::binary);
  if (raw)
    must(raw.read((char *)ranks, bytes) && raw.peek() == EOF);
  else {
    ifstream in(path + ".zst", ios::binary | ios::ate);
    must(bool(in));
    vector<char> input(in.tellg());
    in.seekg(0);
    must(bool(in.read(input.data(), input.size())));
    must(ZSTD_decompress(ranks, bytes, input.data(), input.size()) == bytes);
  }
  unsigned char sha[32];
  char hex[65];
  must(SHA256((const unsigned char *)ranks, bytes, sha));
  for (int i = 0; i < 32; ++i)
    sprintf(hex + 2 * i, "%02x", sha[i]);
  return hex;
}
struct Worker {
  short *ranks;
  Tally *device;
  cudaStream_t stream;
  Worker() {
    check(cudaMallocManaged(&ranks, bytes));
    check(cudaMalloc(&device, sizeof(Tally)));
    check(cudaStreamCreateWithFlags(&stream, cudaStreamNonBlocking));
  }
  ~Worker() {
    cudaStreamDestroy(stream);
    cudaFree(device);
    cudaFree(ranks);
  }
  void run(string root, string dest, string digest, string name) {
    auto f = material(name);
    must(f.count == 5);
    must(digest == readRanks(root + "/" + name + ".i16", ranks));
    Tally a{}, b{};
    fill_n(a.first, 512, ~0u);
    fill_n(b.first, 512, ~0u);
    check(
        cudaMemcpyAsync(device, &a, sizeof a, cudaMemcpyHostToDevice, stream));
    reduceTurns<<<4096, 256, 0, stream>>>((short2 *)ranks, device);
    check(cudaGetLastError());
    check(
        cudaMemcpyAsync(&a, device, sizeof a, cudaMemcpyDeviceToHost, stream));
    check(cudaStreamSynchronize(stream));
    cpu(f, ranks, b);
    int labels = count(f.men, f.men + 5, f.men[0]);
    long long size = 64LL * 63 * 62 * 61 * 60;
    for (int i = 1; i < 5; ++i)
      size /= 1 + count(f.men + 1, f.men + i, f.men[i]);
    for (int i = 0; i < 9; ++i)
      size -= a.count[i];
    must(size >= 0);
    a.count[4] = size;
    for (int i = 0; i < 521; ++i)
      must(a.count[i] == b.count[i] && a.count[i] % labels == 0);
    for (int i = 0; i < 512; ++i)
      must(a.first[i] == b.first[i]);
    string final = dest + "/" + name + ".csv";
    ofstream out(final + ".tmp");
    out.exceptions(ios::badbit | ios::failbit);
    out << name;
    for (int i = 0; i < 9; ++i)
      out << "," << a.count[i] / labels;
    out << "\n";
    for (int k = 0; k < 512; ++k)
      if (a.count[9 + k]) {
        U ix = a.first[k];
        string pos = fen(f, ix);
        out << name << "," << (k >= 256 ? "WW" : "LL") << "," << k % 256 << ","
            << a.count[9 + k] / labels << "," << ix << ","
            << pos.substr(0, pos.find(' ')) << "," << abs(ranks[ix]) - 1 << ","
            << abs(ranks[ix + 1]) - 1 << "\n";
      }
    out.close();
    must(rename((final + ".tmp").c_str(), final.c_str()) == 0);
  }
};
int main(int argc, char **argv) {
  if (argc != 3)
    return 2;
  vector<pair<string, string>> jobs;
  string hash, file;
  while (cin >> hash >> file)
    jobs.emplace_back(hash, file.substr(0, 6));
  int failures = 0;
#pragma omp parallel reduction(+ : failures)
  {
    Worker worker;
#pragma omp for schedule(dynamic, 1)
    for (int i = 0; i < int(jobs.size()); ++i) {
      try {
        worker.run(argv[1], argv[2], jobs[i].first, jobs[i].second);
      } catch (const exception &e) {
        cerr << jobs[i].second << " " << e.what() << "\n";
        ++failures;
      }
    }
  }
  return failures != 0;
}
