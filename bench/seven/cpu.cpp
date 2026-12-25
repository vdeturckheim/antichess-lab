// Matched Linux CPU port. Same predecessor rule, 32-bit ranks and events.
// On ARM use the RBIT instruction for file reflections.
#include <algorithm>
#include <memory>
#include <omp.h>
#define CPU_SEVEN
#define __device__
#define __clzll __builtin_clzll
#define __popcll __builtin_popcountll
#define __ffs __builtin_ffs
using std::max;
using std::min;
inline unsigned long long __brevll(unsigned long long x) {
#ifdef __aarch64__
  asm("rbit %0,%1" : "=r"(x) : "r"(x));
  return x;
#else
  for (auto [n, m] : {std::pair{1, 0x5555555555555555ULL},
                      {2, 0x3333333333333333ULL},
                      {4, 0x0f0f0f0f0f0f0f0fULL}})
    x = ((x >> n) & m) | ((x & m) << n);
  return __builtin_bswap64(x);
#endif
}
inline int atomicCAS(int *p, int x, int y) {
  __atomic_compare_exchange_n(p, &x, y, false, __ATOMIC_RELAXED,
                              __ATOMIC_RELAXED);
  return x;
}
inline int atomicAdd(int *p, int) {
  return __atomic_load_n(p, __ATOMIC_RELAXED);
}
inline void atomicOr(unsigned *p, unsigned m) {
  __atomic_fetch_or(p, m, __ATOMIC_RELAXED);
}
// The dirty flag is thread-private until the end of the round.
inline void atomicExch(unsigned *p, unsigned m) { *p = m; }
#include "solve.cu"
namespace seven {
void cpu(std::string pair, int limit, std::string dir) {
  std::string types = "  NBRQK";
  if (pair.size() != 2 ||
      pair.find_first_not_of("NBRQK") != std::string::npos || limit < 1 ||
      limit > 6)
    throw std::runtime_error("bad arguments");
  for (int j = 0; j <= 64; ++j) {
    choose[0][j] = 1;
    for (int k = 1; k <= 6 && k <= j; ++k)
      choose[k][j] = choose[k][j - 1] + choose[k - 1][j - 1];
  }
  std::vector<short> prev;
  for (int n = 1; n <= limit; ++n) {
    U span = choose[n][64], size = 32 * span;
    auto name = std::string(n, pair[0]) + "v" + pair[1];
    std::vector<short> ranks(size);
    auto begin = Clock::now();
    std::unique_ptr<int[]> state(new int[size]);
    auto events = std::make_unique<U[]>(span),
         next = std::make_unique<U[]>(span);
    Layer g{n,
            int(types.find(pair[0])),
            int(types.find(pair[1])),
            span,
            state.get(),
            events.get(),
            next.get(),
            nullptr,
            &tables};
    // Sixteen consecutive placements own one word, so no sharing in seed.
#pragma omp parallel for schedule(static)
    for (U word = 0; word < span; ++word)
      for (U j = 0; j < 16; ++j)
        seedAt(g, prev.data(), 16 * word + j);
    U work = 1;
    int depth = bias;
    while (work) {
      if (++depth >= bias + 32767)
        throw std::runtime_error("depth");
      work = 0;
#pragma omp parallel reduction(| : work)
      {
        Layer local = g;
        local.dirty = &work;
#pragma omp for schedule(dynamic, 512)
        for (U w = 0; w < span; ++w)
          if (g.events[w])
            propagateAt(local, depth, w);
      }
      std::swap(g.events, g.next);
    }
#pragma omp parallel for schedule(static)
    for (U i = 0; i < size; ++i)
      packAt(g, ranks.data(), i);
    auto solved = Clock::now();
    state.reset();
    events.reset();
    next.reset();
    verify7(n, g.white, g.black, ranks.data(), prev.data());
    auto done = Clock::now();
    std::cerr << name << " rounds=" << depth - bias << " cpu_s="
              << std::chrono::duration<double>(solved - begin).count()
              << " verify_s="
              << std::chrono::duration<double>(done - solved).count()
              << " entries=" << size << std::endl;
    std::ofstream file(dir + "/" + name + ".i16", std::ios::binary);
    file.exceptions(std::ios::failbit | std::ios::badbit);
    file.write(reinterpret_cast<char *>(ranks.data()), size_t(size) * 2);
    file.close();
    prev.swap(ranks);
  }
}
} // namespace seven
int main(int argc, char **argv) try {
  if (argc != 4)
    throw std::runtime_error("cpu NK 6 dir");
  seven::cpu(argv[1], std::stoi(argv[2]), argv[3]);
} catch (std::exception &e) {
  std::cerr << e.what() << "\n";
  return 1;
}
