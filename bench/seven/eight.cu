// Seven identical pieces against one. The GPU and verifier share one
// rank array in unified memory. Keep counts and signed ranks in 16 bits.
#define EIGHT_MAN
#include "solve.cu"
template <class T> T *sharedArray(size_t count) {
  T *p;
  check(cudaMallocManaged(&p, sizeof(T) * count));
  return p;
}
void compute(std::string pair, int n, const char *input, const char *output) {
  std::string types = "  NBRQK";
  if (pair.size() != 2 ||
      pair.find_first_not_of("NBRQK") != std::string::npos || n < 2 || n > 7)
    throw std::runtime_error("bad arguments");
  U c[8][65]{};
  for (int i = 0; i <= 64; i++) {
    c[0][i] = 1;
    for (int k = 1; k <= 7 && k <= i; k++)
      c[k][i] = c[k][i - 1] + c[k - 1][i - 1];
  }
  check(cudaMemcpyToSymbol(choose, c, sizeof c));
  auto lookup = alloc<Tables>(1);
  check(cudaMemcpy(lookup, &tables, sizeof tables, cudaMemcpyHostToDevice));
  U span = c[n][64];
  Id size = Id(32) * span, lower = Id(32) * c[n - 1][64];
  auto prev = sharedArray<short>(lower);
  std::ifstream in(input, std::ios::binary);
  if (!in.read(reinterpret_cast<char *>(prev), 2 * lower) || in.peek() != EOF)
    throw std::runtime_error("previous rank size");
  for (Id i = 0; i < lower; i++)
    if (std::abs(int(prev[i])) > 32000)
      throw std::runtime_error("previous rank range");
  auto start = Clock::now();
  Layer g{n,
          int(types.find(pair[0])),
          int(types.find(pair[1])),
          span,
          sharedArray<short>(size),
          alloc<U>(span),
          alloc<U>(span),
          alloc<U>(1),
          lookup};
  check(cudaMemset(g.events, 0, 4ull * span));
  check(cudaMemset(g.next, 0, 4ull * span));
  seed<<<(size / 2 + 255) / 256, 256>>>(g, prev);
  check(cudaGetLastError());
  U work = 1;
  int depth = bias;
  while (work) {
    if (++depth >= 32766)
      throw std::runtime_error("depth");
    check(cudaMemset(g.dirty, 0, 4));
    propagate<<<(span + 255) / 256, 256>>>(g, depth);
    check(cudaGetLastError());
    check(cudaMemcpy(&work, g.dirty, 4, cudaMemcpyDeviceToHost));
    std::swap(g.events, g.next);
  }
  pack<<<(size + 255) / 256, 256>>>(g, g.state);
  check(cudaGetLastError());
  check(cudaDeviceSynchronize());
  auto solved = Clock::now();
  std::cerr << std::string(n, pair[0]) << "v" << pair[1] << " entries=" << size
            << " rounds=" << depth - bias << " gpu_s="
            << std::chrono::duration<double>(solved - start).count() << " "
            << std::flush;
  check(cudaFree(g.events));
  check(cudaFree(g.next));
  check(cudaFree(g.dirty));
  verify7(n, g.white, g.black, g.state, prev);
  std::cerr << "verify_s="
            << std::chrono::duration<double>(Clock::now() - solved).count()
            << std::endl;
  std::ofstream file(output, std::ios::binary);
  file.exceptions(std::ios::badbit | std::ios::failbit);
  file.write(reinterpret_cast<const char *>(g.state), 2 * size);
  file.close();
  check(cudaFree(prev));
  check(cudaFree(g.state));
  check(cudaFree(lookup));
}
}
int main(int argc, char **argv) try {
  if (argc != 5)
    throw std::runtime_error("eight NN 7 previous.i16 output.i16");
  seven::compute(argv[1], std::stoi(argv[2]), argv[3], argv[4]);
} catch (const std::exception &e) {
  std::cerr << e.what() << std::endl;
  return 1;
}
