// Clock-aware five-piece audit. Reuse the unclocked material/index codec
// and the separately written CPU edge map. Both passes use a fresh table.
#define main five_generator_main
#include "../five/five.cu"
#undef main
#include <array>
#include <atomic>
#include <cstdint>
#include <omp.h>
#include <sstream>

namespace study {
// n: clocked DTM + 1 (0 = draw); policy bits: some or all DTM policies win.
// first: would the result survive if the clock were disabled after ONE capture?
struct Value {
  uint16_t n;
  uint8_t policy, first;
  bool operator==(const Value &) const = default;
};
static_assert(sizeof(Value) == 4);
template <class T> struct Buffer {
  T *p;
  Buffer(size_t size) { check(cudaMalloc(&p, size * sizeof(T))); }
  ~Buffer() { cudaFree(p); }
  Buffer(const Buffer &) = delete;
};
constexpr int N = 22 * 65 * 65 * 65 * 65;
constexpr int chunk = 8192, K = (N + chunk - 1) / chunk;
double elapsed(Clock::time_point t) {
  return std::chrono::duration<double>(Clock::now() - t).count();
}
__device__ Value evaluate(Five f, const Tables &lookup, const Rank *rank,
                          const Value *prev, const Value *fresh, int id,
                          int t) {
  int d = rank[id];
  Value good = {uint16_t(abs(d)), 3, 1};
  if (abs(d) <= t + 1)
    return good;
  Board b{};
  f.decode(id, b);
  MoveBuffer<108> ml;
  expand(b, lookup, ml);
  if (ml.count <= 0)
    return good;
  bool cap = b.side[1 - b.turn] & bit(ml.moves[0].to);
  // In the subset pass every capture enters a three-piece table or smaller.
  if (cap && !fresh)
    return good;
  if (!cap && !t)
    return {};
  bool win = d > 0, first = !win, some = !win, all = true, hold = true;
  int dt = win ? 32767 : 0;
  for (int j = 0; j < ml.count; ++j) {
    int next = f.child(ml.moves[j], b.turn);
    if (win && rank[next] >= 0)
      continue;
    Value z = cap ? fresh[next] : prev[next];
    if (win) {
      if (z.n)
        dt = min(dt, int(z.n));
      first |= cap || z.first;
      if (rank[next] == 1 - d) {
        some |= z.policy & 1;
        all &= bool(z.policy & 2);
      }
    } else {
      hold &= z.n != 0;
      dt = max(dt, int(z.n));
      first &= cap || z.first;
      some &= z.policy & 1;
      all &= bool(z.policy & 2);
    }
  }
  if (dt == 32767 || !hold)
    return {0, 0, uint8_t(first)};
  return {uint16_t(dt + 1), uint8_t(int(some) + 2 * int(all)), uint8_t(first)};
}
__global__ void layer(Five f, const Tables *lookup, const Rank *raw,
                      const Value *prev, const Value *fresh, Value *next,
                      Value *packed, const int *indices, int n, int t) {
  int i = blockDim.x * blockIdx.x + threadIdx.x;
  if (i >= n)
    return;
  int id = indices[i];
  auto v = evaluate(f, *lookup, raw, prev, fresh, id, t);
  packed[i] = v;
  next[id] = v;
}
// Audit the residual symmetry left by the anchor. The indices with no anchor
// cover the whole board. The four diagonal triangle squares have one further
// reflection each. All transformed ranks must agree, including draws.
int reflected(const Five &f, int id, int mask) {
  int squares[5];
  for (int i = 1; i < 5; ++i) {
    squares[i] = Five::flip(f.sq[i], mask);
    for (int j = i;
         j > 1 && f.men[j] == f.men[j - 1] && squares[j] < squares[j - 1]; --j)
      std::swap(squares[j], squares[j - 1]);
  }
  int x = id / (2 * 65 * 65 * 65 * 65);
  for (int i = 4; i >= 1; --i)
    x = x * 65 + squares[i];
  return 2 * x + id % 2;
}
struct Row {
  int id, start;
  short count, weight;
};
struct Block {
  std::vector<Row> rows;
  std::vector<int> edges;
  int offset;
};
std::vector<int> prepare(Five layout, bool full, const std::vector<Rank> &raw,
                         std::vector<Block> &graph) {
  long long errors = 0, residual = 0, placements = 0;
  std::atomic<size_t> reserved = 0;
#pragma omp parallel for schedule(dynamic, 1)                                  \
    reduction(+ : errors, residual, placements)
  for (int k = 0; k < K; ++k) {
    auto &g = graph[k];
    for (int i = k * chunk; i < std::min(N, (k + 1) * chunk); ++i) {
      Five f = layout;
      Board b{};
      if (!f.decode(i, b)) {
        errors += raw[i] != 0;
        continue;
      }
      int n = 0;
      for (int j = 0; j < 5; ++j)
        n += f.sq[j] != 64;
      if ((n == 5) != full)
        continue;
      if (n <= 3 && std::abs(raw[i]) > 48)
        ++errors;
      int a = f.sq[0];
      if (a == 64 || a % 8 == a / 8) {
        ++residual;
        errors += raw[i] != raw[reflected(f, i, 64)];
        if (a == 64)
          errors += raw[i] != raw[reflected(f, i, 7)];
      }
      int weight = a == 64 ? 1 : a % 8 == a / 8 ? 4 : 8;
      placements += weight;
      // Recompute the Bellman sign and distance including raw draws.
      Position p{};
      p.side = i & 1;
      bool enemy = false;
      for (int j = 0; j < 5; ++j)
        if (f.sq[j] != 64) {
          p.squares[f.sq[j]] = f.men[j];
          enemy |= color(f.men[j]) != p.side;
        }
      auto m = legal(p);
      bool cap = m.count && p.squares[m.items[0].to];
      int best = 32767, worst = 0, start = g.edges.size();
      bool draw = false;
      if (enemy) {
        for (int j = 0; j < m.count; ++j) {
          int e = refChild(f, m.items[j], p.side);
          int r = raw[e];
          if (raw[i] && (!cap || full))
            g.edges.push_back(e);
          if (r < 0)
            best = std::min(best, -r);
          if (!r)
            draw = true;
          worst = std::max(worst, r);
        }
      }
      int want = !enemy         ? -1
                 : !m.count     ? 1
                 : best < 32767 ? best + 1
                 : draw         ? 0
                                : -1 - worst;
      errors += want != raw[i];
      if (raw[i]) {
        int count = int(g.edges.size()) - start;
        g.rows.push_back(
            {i, start, short(cap ? -count : count), short(weight)});
      }
    }
    auto bytes =
        g.rows.capacity() * sizeof(Row) + g.edges.capacity() * sizeof(int);
    if (reserved.fetch_add(bytes) + bytes > (size_t(49) << 30)) {
      std::cerr << "CPU adjacency exceeds 49 GiB budget\n";
      std::abort();
    }
  }
  if (errors)
    throw std::runtime_error("raw table or residual symmetry mismatch " +
                             std::to_string(errors));
  if (full) {
    long long possible = 2LL * 64 * 63 * 62 * 61 * 60;
    for (int i = 1; i < 5; ++i) {
      int copies = 1;
      for (int j = 1; j < i; ++j)
        copies += layout.men[j] == layout.men[i];
      possible /= copies;
    }
    if (possible != placements)
      throw std::runtime_error("orbit weight mismatch");
  }
  size_t count = 0;
  for (auto &g : graph) {
    g.offset = count;
    count += g.rows.size();
  }
  std::vector<int> ids(count);
  for (auto &g : graph)
    for (size_t j = 0; j < g.rows.size(); ++j)
      ids[g.offset + j] = g.rows[j].id;
  std::cerr << " rows=" << count << " graph_bytes=" << reserved.load()
            << " residual=" << residual;
  return ids;
}
// CPU recurrence over the square-array graph, using distinct counts instead
// of the GPU's min/max boolean reductions. Signed edges flag mandatory
// captures.
Value reference(const Row &row, const Block &g, const std::vector<Rank> &raw,
                const std::vector<Value> &prior, const std::vector<Value> &base,
                int t) {
  int d = raw[row.id];
  if (!row.count || std::abs(d) <= t + 1)
    return {uint16_t(std::abs(d)), 3, 1};
  if (!t && row.count > 0)
    return {};
  int best = 0, worst = 0, opt = 0, some = 0, all = 0, wins = 0, resets = 0,
      n = std::abs(row.count);
  for (int j = row.start; j < row.start + n; ++j) {
    int e = g.edges[j];
    if (d > 0 && raw[e] >= 0)
      continue;
    auto v = (row.count < 0 ? base : prior)[e];
    resets += row.count < 0 || v.first;
    wins += v.n != 0;
    worst = std::max(worst, int(v.n));
    if (v.n && (!best || v.n < best))
      best = v.n;
    if (d > 0 && raw[e] + d != 1)
      continue;
    ++opt;
    some += (v.policy & 1) != 0;
    all += v.policy == 3;
  }
  auto first = uint8_t(d < 0 ? resets == n : resets > 0);
  if ((d < 0 && wins < n) || !wins)
    return {0, 0, first};
  return {uint16_t((d < 0 ? worst : best) + 1),
          uint8_t((d < 0 ? some == opt : some > 0) + (all == opt ? 2 : 0)),
          first};
}
struct Stats {
  long long total = 0, drawn = 0, hidden = 0, delay = 0, must = 0, tie = 0;
  int maxExtra = 0, extraId = -1, hiddenId = -1, maxDtm = 0;
  void add(int id, int n, int w, Value v) {
    total += w;
    if (!v.n) {
      drawn += w;
      if (v.first) {
        hidden += w;
        if (hiddenId < 0)
          hiddenId = id;
      }
      return;
    }
    if (v.policy == 0)
      must += w;
    if (v.policy == 1)
      tie += w;
    if (v.n > n)
      delay += w;
    if (v.n - n > maxExtra) {
      maxExtra = v.n - n;
      extraId = id;
    }
    maxDtm = std::max(maxDtm, v.n - 1);
  }
  void unlabel(int n) {
    // A distinguished copy was labelled in classes with no singleton.
    // Every complete placement admits exactly n such labellings.
    for (auto *x : {&total, &drawn, &hidden, &delay, &must, &tie}) {
      if (*x % n)
        throw std::runtime_error("anchor-label inconsistency");
      *x /= n;
    }
  }
  void merge(const Stats &x) {
    total += x.total;
    drawn += x.drawn;
    hidden += x.hidden;
    delay += x.delay;
    must += x.must;
    tie += x.tie;
    maxDtm = std::max(maxDtm, x.maxDtm);
    if (x.maxExtra > maxExtra) {
      maxExtra = x.maxExtra;
      extraId = x.extraId;
    }
    if (hiddenId < 0)
      hiddenId = x.hiddenId;
  }
};
using Counts = std::array<Stats, 4>;
std::string example(Five f, int id, int h) {
  if (id < 0)
    return "";
  auto s = fen(f, id);
  return s.substr(0, s.size() - 3) + std::to_string(h) + " 1";
}
// Reconstruct every legal move at a representative decision in the
// original board coordinates. Child scores are from the mover's perspective.
std::string decision(const std::string &name, const std::string &kind, Five f,
                     int id, int h, const std::vector<Rank> &raw,
                     const std::vector<Value> &prior,
                     const std::vector<Value> &fresh, int expected) {
  Board b{};
  if (!f.decode(id, b))
    throw std::runtime_error("bad example");
  Position p{};
  p.side = id & 1;
  for (int i = 0; i < 5; ++i)
    p.squares[f.sq[i]] = f.men[i];
  auto moves = legal(p);
  std::ostringstream s;
  int minWin = 32767, maxLoss = 0;
  bool draw = false;
  auto sq = [](int x) {
    return std::string{char('a' + x % 8), char('1' + x / 8)};
  };
  for (int j = 0; j < moves.count; ++j) {
    Move m = moves.items[j];
    bool cap = p.squares[m.to];
    int child = refChild(f, m, p.side);
    Value v = cap ? fresh[child] : h == 99 ? Value{} : prior[child];
    int sign = (raw[child] < 0) - (raw[child] > 0);
    int cost = sign * v.n;
    if (cost > 0)
      minWin = std::min(minWin, cost);
    else if (cost < 0)
      maxLoss = std::max(maxLoss, -cost);
    else
      draw = true;
    s << name << "," << kind << "," << example(f, id, h) << ","
      << raw[id] - (raw[id] > 0 ? 1 : -1) << "," << expected << ","
      << sq(m.from) << sq(m.to) << "," << int(cap) << "," << -raw[child] << ","
      << cost << "\n";
  }
  int best = minWin < 32767 ? minWin : draw ? 0 : -maxLoss;
  if (best != expected)
    throw std::runtime_error("decision disagrees with DP");
  return s.str();
}
void run(std::string name, std::string path, const std::string &decisions) {
  auto start = Clock::now();
  Five f = material(name);
  if (f.count != 5)
    throw std::runtime_error("need exactly five men");
  int labels = std::count(f.men, f.men + 5, f.men[0]);
  std::ofstream examples;
  std::string longest;
  int peak = 0;
  if (!decisions.empty()) {
    examples.exceptions(std::ios::badbit | std::ios::failbit);
    examples.open(decisions);
    examples << "material,case,fen,unclocked,clocked,move,capture,unclocked_"
                "move,clocked_move\n";
  }
  std::vector<Rank> raw(N);
  std::ifstream file(path, std::ios::binary);
  if (!file.read(reinterpret_cast<char *>(raw.data()), N * sizeof(Rank)) ||
      file.peek() != EOF)
    throw std::runtime_error("wrong table size");
  init();
  Buffer<Rank> ranks(N);
  Buffer<Tables> lookup(1);
  check(cudaMemcpy(ranks.p, raw.data(), N * sizeof(Rank),
                   cudaMemcpyHostToDevice));
  check(cudaMemcpy(lookup.p, &tables, sizeof(Tables), cudaMemcpyHostToDevice));
  std::vector<Value> fresh(N), prior(N);
  Buffer<Value> base(N), x(N), y(N);
  for (bool full : {false, true}) {
    auto prep = Clock::now();
    std::cerr << name << " pass=" << (full ? 5 : 4) << std::flush;
    std::vector<Block> graph(K);
    auto ids = prepare(f, full, raw, graph);
    int n = ids.size();
    Buffer<int> selected(n);
    Buffer<Value> buffer(n);
    check(cudaMemcpy(selected.p, ids.data(), n * sizeof(int),
                     cudaMemcpyHostToDevice));
    check(cudaMemset(x.p, 0, N * sizeof(Value)));
    check(cudaMemset(y.p, 0, N * sizeof(Value)));
    std::fill(prior.begin(), prior.end(), Value{});
    std::vector<Counts> counts(K);
    std::vector<Value> out(n);
    std::cerr << " prep_s=" << elapsed(prep) << std::flush;
    double gpu = 0, cpu = 0;
    for (int t = 0; t < 100; ++t) {
      auto tick = Clock::now();
      layer<<<(n + 255) / 256, 256>>>(f, lookup.p, ranks.p, x.p,
                                      full ? base.p : nullptr, y.p, buffer.p,
                                      selected.p, n, t);
      check(cudaGetLastError());
      check(cudaMemcpy(out.data(), buffer.p, n * sizeof(Value),
                       cudaMemcpyDeviceToHost));
      std::swap(x.p, y.p);
      gpu += elapsed(tick);
      tick = Clock::now();
      int errors = 0;
#pragma omp parallel for schedule(dynamic, 4) reduction(+ : errors)
      for (int k = 0; k < K; ++k) {
        const Block &g = graph[k];
        Counts s{};
        for (int j = 0; j < int(g.rows.size()); ++j) {
          const Row &row = g.rows[j];
          int id = row.id, d = std::abs(raw[id]);
          Value want = reference(row, g, raw, prior, fresh, t),
                v = out[g.offset + j];
          if (v != want || v.policy == 2 || (v.n && (!v.first || v.n < d)) ||
              (v.policy && v.n != d) ||
              (t && prior[id].n && (!v.n || v.n > prior[id].n)))
            ++errors;
          if (full)
            s[(id & 1) * 2 + (raw[id] < 0)].add(id, d, row.weight, v);
        }
        counts[k] = s;
      }
      if (errors)
        throw std::runtime_error("clock layer " + std::to_string(t) +
                                 " errors=" + std::to_string(errors));
      if (full) {
        Counts total{};
        for (auto &s : counts)
          for (int j = 0; j < 4; ++j)
            total[j].merge(s[j]);
        for (int j = 0; j < 4; ++j) {
          auto &s = total[j];
          s.unlabel(labels);
          if (!decisions.empty()) {
            if (s.hiddenId >= 0 && t == 99)
              examples << decision(name, "hidden", f, s.hiddenId, 0, raw, prior,
                                   fresh, 0);
            if (s.extraId >= 0 && (t == 99 || s.maxExtra > peak)) {
              int d = (raw[s.extraId] > 0 ? 1 : -1) *
                      (std::abs(raw[s.extraId]) - 1 + s.maxExtra);
              if (t == 99)
                examples << decision(name, "slower", f, s.extraId, 0, raw,
                                     prior, fresh, d);
              if (s.maxExtra > peak) {
                peak = s.maxExtra;
                longest = decision(name, "peak", f, s.extraId, 99 - t, raw,
                                   prior, fresh, d);
              }
            }
          }
          std::cout << name << "," << (j >= 2 ? "b" : "w") << ","
                    << ((j & 1) ? "loss" : "win") << "," << 99 - t << ","
                    << s.total << "," << s.drawn << "," << s.hidden << ","
                    << s.delay << "," << s.must << "," << s.tie << ","
                    << s.maxDtm << "," << s.maxExtra << ","
                    << example(f, s.extraId, 99 - t) << ","
                    << example(f, s.hiddenId, 99 - t) << "\n";
        }
      }
#pragma omp parallel for
      for (int i = 0; i < n; ++i)
        prior[ids[i]] = out[i];
      cpu += elapsed(tick);
    }
    if (!full) {
      fresh.swap(prior);
      check(cudaMemcpy(base.p, fresh.data(), N * sizeof(Value),
                       cudaMemcpyHostToDevice));
    }
    std::cerr << " gpu_and_copy_s=" << gpu << " verify_s=" << cpu
              << " elapsed_s=" << elapsed(start) << "\n";
  }
  if (!decisions.empty())
    examples << longest;
}
} // namespace study
int main(int argc, char **argv) try {
  if (argc != 3 && argc != 4)
    throw std::runtime_error("five-clock MATERIAL TABLE.i16 [decisions.csv]");
  std::cout << "material,turn,unclocked,halfmove_clock,decisive,drawn,hidden_"
               "after_reset,slower,must_deviate,tie_sensitive,max_dtm,max_"
               "extra_plies,extra_fen,reset_fen\n";
  study::run(argv[1], argv[2], argc == 4 ? argv[3] : "");
} catch (const std::exception &e) {
  std::cerr << e.what() << "\n";
  return 1;
}
