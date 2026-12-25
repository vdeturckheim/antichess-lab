// White n identical pieces, Black one southbound pawn. Use rank order,
// then turn order. No recursion along a quiet cycle is possible here.
#define EIGHT_MAN
#include "../seven/solve.cu"
struct Frontier {
  short *now, *prev;
#ifdef PACK_PROMOTION
  signed char *promote[5], *capture[5];
  static constexpr int stride = 2;
#else
  short *promote[5], *capture[5];
  static constexpr int stride = 1;
#endif
  __device__ int value(Bits w, int s, Layer g, bool take) const {
    Id key = g.encode(w, s, g.n - take, 0);
    if (s < 8) {
      int top = -32767;
      for (int i = 0; i < 5; i++)
        top = max(top, score((take ? capture[i] : promote[i])[key / stride]));
      return top;
    }
    // encode normally folds ranks. Undo that fold for pawns.
    if (s >= 32)
      key = g.encode(w, s ^ 56, g.n - take, 0);
    key %= 8ULL * choose[g.n - take][64];
    key += Id(s / 8 - 1) * 8 * choose[g.n - take][64];
    return score((take ? prev : now)[key]);
  }
  // Higher is better. Winning scores decrease with time. Encode draw
  // between the two signs. Scores outside +/-16000 are rejected on CPU.
  __device__ static int score(int r) {
    return r < 0 ? 32766 + r : r > 0 ? r - 32766 : 0;
  }
  __device__ static int rank(int best) {
    return best == -32767 ? 1
           : best > 0     ? 32767 - best
           : best < 0     ? -32767 - best
                          : 0;
  }
};
__global__ void step(Layer g, Frontier f, int y, bool white) {
  Id i = Id(blockIdx.x) * blockDim.x + threadIdx.x;
  if (i >= 4ULL * g.span)
    return;
  int x;
  Bits w = g.decode(i, x);
  int s = 8 * y + x;
  Id id = 8ULL * (y - 1) * g.span + 2 * i + (!white);
  if (w & bit(s)) {
    f.now[id] = 0;
    return;
  }
  int best = -32767;
  if (white) {
    for (Bits v = w; v; v &= v - 1) {
      int a = low(v);
      Bits to = g.attacks(g.white, a, w | bit(s));
      if (to & bit(s)) {
        f.now[id] = -2;
        return;
      }
      for (to &= ~w; to; to &= to - 1) {
        Id key = g.encode(w ^ bit(a) ^ bit(low(to)), x, g.n, 1);
        best = max(best, f.score(f.now[8ULL * (y - 1) * g.span + key]));
      }
    }
  } else {
    int t = s - 8;
    Bits victims = w & (bit(t + 1) | (x ? bit(t - 1) : 0));
    if (victims) {
      for (; victims; victims &= victims - 1) {
        int a = low(victims);
        if (g.n == 1)
          best = f.score(1);
        else
          best = max(best, f.value(w ^ bit(a), a, g, true));
      }
    } else if (!(w & bit(t))) {
      best = f.value(w, t, g, false);
      if (y == 6 && !(w & bit(t - 8)))
        best = max(best, f.value(w, t - 8, g, false));
    }
  }
  f.now[id] = f.rank(best);
}
} // namespace seven
#include "audit.hpp"
using namespace seven;
short *buffer(size_t len) {
  short *p;
  check(cudaMallocManaged(&p, 2 * len));
  return p;
}
int main(int argc, char **argv) try {
  std::string types = "  NBRQK";
  if (argc != 4 || std::string(argv[1]).size() != 1 ||
      types.find(*argv[1]) < 2 || types.find(*argv[1]) == std::string::npos)
    throw std::runtime_error("pawn K 6 dir");
  int limit = std::stoi(argv[2]), pc = types.find(*argv[1]);
  if (limit < 1 || limit > 7)
    throw std::runtime_error("bad limit");
  std::string dir = argv[3];
  U c[8][65]{};
  for (int s = 0; s <= 64; s++) {
    c[0][s] = 1;
    for (int k = 1; k <= 7 && k <= s; k++)
      c[k][s] = c[k][s - 1] + c[k - 1][s - 1];
  }
  check(cudaMemcpyToSymbol(choose, c, sizeof c));
  auto rules = alloc<Tables>(1);
  check(cudaMemcpy(rules, &tables, sizeof tables, cudaMemcpyHostToDevice));
  Frontier f{};
#ifdef PACK_PROMOTION
  if (limit < 2)
    throw std::runtime_error("bad boundary");
  auto old = std::string(limit - 1, types[pc]) + "v";
  U smaller = c[limit - 1][64];
  f.prev = buffer(48ULL * smaller);
  auto read = [](const std::string &file, void *dst, size_t size) {
    std::ifstream in(file, std::ios::binary);
    in.exceptions(std::ios::badbit | std::ios::failbit);
    in.read((char *)dst, size);
    if (in.peek() != EOF)
      throw std::runtime_error("wrong boundary size");
  };
  read(dir + "/" + old + "P.i16", f.prev, 96ULL * smaller);
  for (int k = 0; k < 5; k++) {
    check(cudaMallocManaged(&f.capture[k], 4ULL * smaller));
    read(dir + "/" + old + types[k + 2] + ".i8", f.capture[k], 4ULL * smaller);
  }
  int first = limit;
#else
  if (limit > 6)
    throw std::runtime_error("use packed mode for eight men");
  int first = 1;
#endif
  for (int n = first; n <= limit; n++) {
    auto name = std::string(n, types[pc]) + "v";
    U span = c[n][64];
    for (int k = 0; k < 5; k++) {
#ifdef PACK_PROMOTION
      check(cudaMallocManaged(&f.promote[k], 4ULL * span));
      read(dir + "/" + name + types[k + 2] + ".i8", f.promote[k], 4ULL * span);
#else
      auto file = dir + "/" + name + types[k + 2] + ".i16";
      std::ifstream in(file, std::ios::binary);
      in.exceptions(std::ios::badbit | std::ios::failbit);
      f.promote[k] = buffer(8ULL * span);
      in.read((char *)f.promote[k], 16ULL * span);
#endif
    }
    auto start = Clock::now();
    f.now = buffer(48ULL * span);
    Layer g{n, pc, 1, span, nullptr, nullptr, nullptr, nullptr, rules};
    for (int y = 1; y <= 6; y++)
      for (int side = 0; side <= 1; side++) {
        step<<<(4ULL * span + 255) / 256, 256>>>(g, f, y, side);
        check(cudaGetLastError());
      }
    check(cudaDeviceSynchronize());
    auto solved = Clock::now();
    audit(n, pc, f);
    auto end = Clock::now();
    std::cerr << name << "P," << 48ULL * span << ","
              << std::chrono::duration<double>(solved - start).count() << ","
              << std::chrono::duration<double>(end - solved).count() << "\n";
    std::ofstream out(dir + "/" + name + "P.i16", std::ios::binary);
    out.exceptions(std::ios::badbit | std::ios::failbit);
    out.write((char *)f.now, 96ULL * span);
    out.close();
    if (f.prev)
      check(cudaFree(f.prev));
    f.prev = f.now;
    for (int k = 0; k < 5; k++) {
      if (f.capture[k])
        check(cudaFree(f.capture[k]));
      f.capture[k] = f.promote[k];
    }
  }
  return 0;
} catch (std::exception &e) {
  std::cerr << e.what() << "\n";
  return 1;
}
