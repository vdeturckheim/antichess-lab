// Exact 5KvK White wins under a deadline on the first capture.
// Later clocks are unrestricted. Independent host CSR verification.
#define SEVEN_LIBRARY
#include "../../seven/solve.cu"
} // namespace seven
#include <omp.h>
using namespace seven;
using Byte = unsigned char;
constexpr U span = 7624512, rows = 32 * span;
__global__ void evaluate(Layer g, const short *raw, Byte *value, int left) {
  U row = blockIdx.x * blockDim.x + threadIdx.x;
  if (row >= rows / 2)
    return;
  int turn = left % 2;
  U i = 2 * row + turn;
  int d = turn ? -raw[i] : raw[i];
  if (d <= 0)
    return;
  --d;
  if (d <= left + 8) {
    value[i] = d;
    return;
  }
  int black;
  Bits white = g.decode(row, black);
  auto adjacent = g.rules->attacks[King][black];
  if (adjacent & white) {
    value[i] = d;
    return;
  }
  int best = turn ? 0 : 255;
  if (turn) {
    for (Bits q = adjacent; q; q &= q - 1) {
      int r = value[g.encode(white, low(q), 5, 0)];
      if (!r) {
        value[i] = 0;
        return;
      }
      best = max(best, 1 + r);
    }
  } else {
    for (Bits q = white; q; q &= q - 1) {
      int s = low(q);
      auto targets = g.rules->attacks[King][s] & ~white;
      for (; targets; targets &= targets - 1) {
        int r =
            value[g.encode((white ^ bit(s)) | bit(low(targets)), black, 5, 1)];
        if (r)
          best = min(best, 1 + r);
      }
    }
  }
  value[i] = best == 255 ? 0 : best;
}
std::vector<short> raw(rows);
std::vector<U> offsets(rows + 1), edges;
void prepare() {
  using namespace verify7_detail;
  Index index;
  Paths path(King);
  for (int phase = 0; phase < 2; ++phase) {
    int errors = 0;
#pragma omp parallel for schedule(dynamic, 512) reduction(+ : errors)
    for (int r = 0; r < int(span); ++r) {
      int a[5];
      index.unrank(r, a);
      Bits mask = 0;
      for (int x : a)
        mask |= bit(x);
      for (int bucket = 0; bucket < 16; ++bucket) {
        U id = 2 * (bucket * span + r);
        if (raw[id] <= 0 && raw[id + 1] >= 0)
          continue;
        int k = bucket % 4 + 8 * (bucket / 4);
        Bits near = 0;
        for (auto &ray : path.ray[k])
          if (ray.size)
            near |= bit(ray.to[0]);
        if (mask & near) {
          if (raw[id] > 0)
            ++errors;
          continue;
        }
        for (int turn = 0; turn < 2; turn++) {
          U i = id + turn;
          if (turn ? raw[i] >= 0 : raw[i] <= 0)
            continue;
          U count = 0;
          auto add = [&](U v) {
            if (phase)
              edges[offsets[i] + count] = v;
            ++count;
          };
          if (!turn) {
            for (int p = 0; p < 5; p++) {
              for (auto &ray : path.ray[a[p]])
                if (ray.size && !(mask & bit(ray.to[0]))) {
                  int t = ray.to[0];
                  U child = 2 * (bucket * span + index.moved(r, a, p, t)) + 1;
                  if (raw[child] < 0)
                    add(child);
                }
            }
          } else {
            for (auto &ray : path.ray[k])
              if (ray.size) {
                int t = ray.to[0];
                U child = 2 * (span * index.bucket[t] +
                               index.reflected(a, index.flip[t], -1));
                if (raw[child] <= 0)
                  ++errors;
                add(child);
              }
          }
          if (!count)
            ++errors;
          if (!phase)
            offsets[i + 1] = count;
          else if (offsets[i + 1] - offsets[i] != count)
            ++errors;
        }
      }
    }
    if (errors)
      throw std::runtime_error("edge errors");
    if (!phase) {
      uint64_t sum = 0;
      for (auto &o : offsets) {
        sum += o;
        if (sum >= 4000000000ULL)
          throw std::runtime_error("overflow");
        o = sum;
      }
      edges.resize(sum);
    }
  }
}
int main(int argc, char **argv) try {
  if (argc != 2)
    throw std::runtime_error("usage: layers KKKKKvK.i16");
  std::ifstream input(argv[1], std::ios::binary);
  if (!input.read(reinterpret_cast<char *>(raw.data()), 2 * rows) ||
      input.peek() != EOF)
    throw std::runtime_error("rank input");
  auto start = Clock::now();
  auto elapsed = [](auto a) {
    return std::chrono::duration<double>(Clock::now() - a).count();
  };
  prepare();
  auto prep = elapsed(start);
  U c[8][65]{};
  for (int i = 0; i <= 64; i++) {
    c[0][i] = 1;
    for (int j = 1; j <= i && j <= 5; j++)
      c[j][i] = c[j - 1][i - 1] + c[j][i - 1];
  }
  if (c[5][64] != span)
    throw std::runtime_error("span");
  check(cudaMemcpyToSymbol(choose, c, sizeof c));
  auto rules = alloc<Tables>(1);
  check(cudaMemcpy(rules, &tables, sizeof tables, cudaMemcpyHostToDevice));
  auto ranks = alloc<short>(rows);
  check(cudaMemcpy(ranks, raw.data(), rows * 2, cudaMemcpyHostToDevice));
  auto values = alloc<Byte>(rows);
  check(cudaMemset(values, 0, rows));
  Layer g{5, King, King, span, nullptr, nullptr, nullptr, nullptr, rules};
  std::vector<Byte> v(rows), host(rows);
  std::cout
      << "first_deadline,turn,white_wins_lost,delayed,max_extra,max_dtm\n";
  double gpu = 0, verify = 0;
  int lastLoss = 0, lastDelay = 0;
  for (int left = 1; left <= 96; left++) {
    auto tick = Clock::now();
    evaluate<<<(rows / 2 + 255) / 256, 256>>>(g, ranks, values, left);
    check(cudaGetLastError());
    check(cudaMemcpy(v.data(), values, rows, cudaMemcpyDeviceToHost));
    gpu += elapsed(tick);
    tick = Clock::now();
    int side = left % 2, errors = 0, loss = 0, delay = 0, extra = 0, maxd = 0;
#pragma omp parallel for schedule(dynamic, 8192)                               \
    reduction(+ : loss, delay, errors) reduction(max : extra, maxd)
    for (int row = 0; row < int(rows / 2); row++) {
      U i = 2 * row + side;
      int d = (side ? -raw[i] : raw[i]) - 1;
      if (d < 0) {
        if (v[i])
          ++errors;
        continue;
      }
      int want = side ? 0 : 255;
      if (offsets[i] == offsets[i + 1])
        want = d;
      else
        for (U j = offsets[i]; j < offsets[i + 1]; j++) {
          int r = host[edges[j]];
          if (side) {
            if (!r) {
              want = 0;
              break;
            }
            want = std::max(want, 1 + r);
          } else if (r)
            want = std::min(want, 1 + r);
        }
      if (want == 255)
        want = 0;
      host[i] = want;
      if (want != v[i] || (want && want < d))
        ++errors;
      if (!want)
        loss += 4;
      if (want > d)
        delay += 4;
      extra = std::max(extra, want - d);
      maxd = std::max(maxd, want);
    }
    if (errors)
      throw std::runtime_error("CPU verification disagrees");
    if (loss)
      lastLoss = left;
    if (delay)
      lastDelay = left;
    verify += elapsed(tick);
    std::cout << left << "," << (side ? "b" : "w") << "," << loss << ","
              << delay << "," << extra << "," << maxd << std::endl;
  }
  std::cerr << "edges,prepare_s,gpu_readback_s,verify_s,elapsed_s,last_loss,"
               "last_delay\n"
            << edges.size() << "," << prep << "," << gpu << "," << verify << ","
            << elapsed(start) << "," << lastLoss << "," << lastDelay << "\n";
} catch (const std::exception &e) {
  std::cerr << e.what() << "\n";
  return 1;
}
