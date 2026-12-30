// Standalone benchmark, sharing the production search and certificate code.
#include "../src/fen.hpp"
#include "../src/gpu.cu"
#include "../src/proof.hpp"
#include <fstream>
#include <numeric>
#include <random>
namespace anti {
#ifndef BATCH_PROOF_CAP
#define BATCH_PROOF_CAP 32768
#endif
constexpr unsigned slots = 1 << 21, cap = BATCH_PROOF_CAP;
struct Entry {
  unsigned ready, owner;
  Board key;
  Node node;
};
// A fingerprint collision can only perturb ordering. No entry can
// supply a terminal value or an edge. Replace estimates on the next visit.
struct Estimate {
  Bits *table;
  unsigned owner;
  State *state;
  __device__ bool find(const Board &, Node &) { return false; }
  __device__ bool wants(const Node &n, unsigned depth) {
    return depth > 0 && depth <= 8 && !n.solved() && n.proof < infinity &&
           n.disproof < infinity;
  }
  __device__ Bits hash(const Board &b) {
    Bits x = b.side[0] * 0x9e3779b97f4a7c15ULL + b.side[1];
    for (int j = 1; j <= 6; j++)
      x = (x ^ b.pieces[j]) * 0xbf58476d1ce4e5b9ULL;
    x ^= (unsigned(b.ep + 1) * 2 + b.turn) * 0x94d049bb133111ebULL;
    return x ^ (x >> 29);
  }
  __device__ void publish(const Board &b, Node n) {
    Bits key = hash(b);
    Bits record = (key & 0xffffffff00000000ULL) | (Bits(owner) << 20) |
                  (smaller(n.proof, 1023) << 10) | smaller(n.disproof, 1023);
    atomicExch(&table[key & ((1u << 24) - 1)], record);
  }
  __device__ void seed(const Board &b, Node &n) {
    Bits key = hash(b);
    Bits record = atomicAdd(&table[key & ((1u << 24) - 1)], 0ULL);
    if (!record || ((record ^ key) >> 32) || ((record >> 20) & 4095) == owner)
      return;
    n.proof = (record >> 10) & 1023;
    n.disproof = record & 1023;
    atomicAdd(&state->hits, 1ULL);
  }
};
struct Cache {
  __device__ void seed(const Board &, Node &) {}
  __device__ bool wants(const Node &n, unsigned) { return n.solved(); }
  Entry *table;
  unsigned owner;
  State *state;
  __device__ Entry &slot(const Board &b) {
    Bits x = b.side[0] * 0x9e3779b97f4a7c15ULL + b.side[1];
    for (int j = 1; j <= 6; j++)
      x = (x ^ b.pieces[j]) * 0xbf58476d1ce4e5b9ULL;
    return table[(x >> 43) ^ unsigned(b.turn) ^ unsigned(b.ep + 1) * 2];
  }
  // A slot is written once. All referenced descendants stay live until replay.
  __device__ void publish(const Board &b, Node n) {
    Entry &e = slot(b);
    cuda::atomic_ref<unsigned, cuda::thread_scope_device> flag(e.ready);
    unsigned expected = 0;
    if (!flag.compare_exchange_strong(expected, 1, cuda::memory_order_relaxed))
      return;
    e.owner = owner;
    e.key = b;
    e.node = n;
    flag.store(2, cuda::memory_order_release);
  }
  __device__ bool find(const Board &b, Node &n) {
    Entry &e = slot(b);
    cuda::atomic_ref<unsigned, cuda::thread_scope_device> flag(e.ready);
    if (flag.load(cuda::memory_order_acquire) != 2 || e.owner == owner)
      return false;
    const Board &a = e.key;
    if (a.turn != b.turn || a.ep != b.ep || a.side[0] != b.side[0] ||
        a.side[1] != b.side[1])
      return false;
    for (int j = 1; j <= 6; j++)
      if (a.pieces[j] != b.pieces[j])
        return false;
    n.first = e.node.first;
    n.count = e.node.count;
    n.proof = e.node.proof;
    n.disproof = e.node.disproof;
    atomicAdd(&state->hits, 1ULL);
    return true;
  }
};
template <Backend P, int share, unsigned limit = 128>
__device__ void searchRoot(unsigned i, const Board *input, State *states,
                           Node *tree, unsigned *pending, const Tables *lookup,
                           unsigned budget, Entry *table, unsigned step,
                           unsigned offset) {
  unsigned base = i * budget;
  Board root = input[i * step + offset];
  State *s = states + i;
  if (!threadIdx.x) {
    s->used = base + 1;
    s->limit = base + budget;
    s->expanded = 1;
    tree[base] = Node{};
    grow(tree, s, base, root, *lookup);
    if constexpr (hinted(P))
      offers(tree, base, root, *lookup);
  }
  __syncthreads();
  unsigned work = 0, leaves = 0;
  auto block = cooperative_groups::this_thread_block();
  while (!s->stop && !tree[base].solved() && tree[base].proof != infinity) {
    if constexpr (share == 2)
      ticketRound<P>(block, root, tree, s, lookup, pending, blockDim.x, base, 0,
                     work, leaves,
                     Estimate{reinterpret_cast<Bits *>(table), i, s}, limit);
    else if constexpr (share == 1)
      ticketRound<P>(block, root, tree, s, lookup, pending, blockDim.x, base, 0,
                     work, leaves, Cache{table, i, s});
    else
      ticketRound<P>(block, root, tree, s, lookup, pending, blockDim.x, base, 0,
                     work, leaves, nullptr, limit);
  }
  if (work)
    atomicAdd(&s->expanded, (unsigned long long)work);
}

template <Backend P, int share, unsigned limit = 128>
__global__ void batch(const Board *input, State *states, Node *tree,
                      unsigned *pending, const Tables *lookup, unsigned budget,
                      Entry *table, unsigned step, unsigned offset) {
  searchRoot<P, share, limit>(blockIdx.x, input, states, tree, pending, lookup,
                              budget, table, step, offset);
}
// One indivisible claim returns both previous counts. CPU takes the low
// end, GPU the high end. Neither owner can pass the other.
__global__ void consume(const Board *input, State *states, Node *tree,
                        unsigned *pending, const Tables *lookup,
                        unsigned budget, unsigned *claims, unsigned n,
                        unsigned maxGpu) {
  __shared__ unsigned ticket;
  while (true) {
    if (!threadIdx.x) {
      unsigned t = atomicAdd_system(claims, 0u);
      while ((t >> 16) < maxGpu && (t & 65535) + (t >> 16) < n) {
        unsigned prior = atomicCAS_system(claims, t, t + 65536u);
        if (prior == t)
          break;
        t = prior;
      }
      ticket = t;
    }
    __syncthreads();
    unsigned t = ticket;
    if ((t & 65535) + (t >> 16) >= n || (t >> 16) >= maxGpu)
      return;
    unsigned i = t >> 16;
    searchRoot<Backend::negamax, false>(i, input, states, tree, pending, lookup,
                                        budget, nullptr, 1, 0);
    __syncthreads();
  }
}
} // namespace anti
#ifndef ANTICHESS_BATCH_LIBRARY
#ifdef FRONTIER_SERVICE
int runFrontier(unsigned nodes, const std::string &policy, std::istream &batchInput,
                std::ostream &batchOutput) {
  static bool initialized = false;
  constexpr int argc = 4;
  auto budgetText = std::to_string(nodes);
  const char *argv[] = {"service", budgetText.c_str(), "0", policy.c_str()};
#elif defined(RESIDENT_CLUSTER)
int residentSearch() {
  static bool initialized = false;
  if (!initialized) check(cudaSetDeviceFlags(cudaDeviceScheduleBlockingSync));
  std::ifstream batchInput("batch");
  std::ofstream batchOutput("job/csv");
  const char *argv[] = {"resident", "3000000", "0", "bands256"};
  constexpr int argc = 4;
#else
int main(int argc, char **argv) {
  auto &batchInput = std::cin;
  auto &batchOutput = std::cout;
#endif
  if (argc < 4)
    throw std::runtime_error(
        "budget repeats "
        "cpu|counter|shared|negamax|even|odd|queue|queuePush|queueReserve ... "
        "(append block count for queues or thread count for other GPU modes)");
#ifdef LEAF_CACHE
#ifdef FRONTIER_SERVICE
  if (!initialized)
#endif
    loadLeaves();
#endif
  unsigned budget = std::stoul(argv[1]);
  int repeats = std::stoi(argv[2]);
  std::vector<Position> pos;
  std::vector<Board> boards;
  std::vector<int> clocks;
  std::string key, fen;
  while (batchInput >> key && std::getline(batchInput, fen)) {
    pos.push_back(parse(fen));
    boards.emplace_back(pos.back());
    std::istringstream fields(fen);
    int h;
    if (!(fields >> key >> key >> key >> key >> h))
      throw std::runtime_error("missing clock");
    clocks.push_back(h);
  }
  int n = pos.size();
  size_t total = size_t(n) * budget;
  if (!n || !budget || total > 4000000000ULL)
    return 1;
  unsigned *claims = nullptr;
  std::vector<int> order(n);
  std::vector<Board> ordered(n);
  for (int a = 3; a < argc; ++a)
    if (std::string(argv[a]).starts_with("queue")) {
      int concurrent = 0;
      check(cudaDeviceGetAttribute(&concurrent,
                                   cudaDevAttrConcurrentManagedAccess, 0));
      if (!concurrent || n > 60000 || omp_get_max_threads() > 1024)
        throw std::runtime_error(
            "queue requires concurrent managed access and bounded counters");
      check(cudaMallocManaged(&claims, sizeof(unsigned)));
      break;
    }
#ifdef RESIDENT_CLUSTER
#ifdef FRONTIER_SERVICE
  constexpr int capacity = 480;
#ifdef FRONTIER_FULL
  constexpr size_t arena = 1800000000;
#elif defined(FRONTIER_DOUBLE)
  constexpr size_t arena = 960000000;
#else
  constexpr size_t arena = 480000000;
#endif
  if (n > capacity || total > arena) return 1;
#else
  static const int capacity = n;
  if (n != capacity) throw std::runtime_error("batch width changed");
#endif
  static Board *input;
  static Tables *lookup;
  static State *states;
  static Node *tree, *packed;
  static unsigned *pending, *sizes;
  static Entry *table;
  if (!initialized) {
#else
  Board *input;
  Tables *lookup;
  State *states;
  Node *tree, *packed;
  unsigned *pending, *sizes;
  Entry *table;
#endif
#ifdef FRONTIER_SERVICE
  // Allocate once at peak width, preserving actual dimensions for each launch.
  int n = capacity;
  size_t total = arena;
#endif
  check(cudaMalloc(&input, n * sizeof(Board)));
  check(cudaMalloc(&lookup, sizeof(Tables)));
  check(cudaMemcpy(lookup, &tables, sizeof(Tables), cudaMemcpyHostToDevice));
  check(cudaMalloc(&states, n * sizeof(State)));
  check(cudaMalloc(&tree, total * sizeof(Node)));
  check(cudaMalloc(&pending, total * sizeof(unsigned)));
  check(cudaMalloc(&table, slots * sizeof(Entry)));
  check(cudaMalloc(&sizes, n * sizeof(unsigned)));
  check(cudaMalloc(&packed, size_t(n) * cap * sizeof(Node)));
#ifdef RESIDENT_CLUSTER
    initialized = true;
  }
#endif
  // Only allocate the optional large arenas requested on the command line.
  Node *mapped = nullptr, *deviceView = nullptr, *managed = nullptr;
  Node *compact = nullptr, *compactDevice = nullptr;
  for (int a = 3; a < argc; ++a) {
    std::string mode = argv[a];
    if (!mapped && mode.starts_with("direct")) {
      check(cudaHostAlloc(&mapped, total * sizeof(Node), cudaHostAllocMapped));
      check(cudaHostGetDevicePointer(&deviceView, mapped, 0));
    }
    if (!managed && mode.starts_with("managed"))
      check(cudaMallocManaged(&managed, total * sizeof(Node)));
    if (!compact && mode.starts_with("compact")) {
      check(cudaHostAlloc(&compact, size_t(n) * cap * sizeof(Node),
                          cudaHostAllocMapped));
      check(cudaHostGetDevicePointer(&compactDevice, compact, 0));
    }
  }
  std::vector<unsigned> counts(n);
  std::vector<State> stats(n);
  std::vector<Dfpn> workers(omp_get_max_threads());
  std::vector<Pressure> weighted(omp_get_max_threads());
  std::vector<int> known(n);
  std::vector<std::vector<Node>> proofs(n);
  omp_set_max_active_levels(1);
  using Clock = std::chrono::steady_clock;
  batchOutput << "budget,threads,trial,mode,verified,ms,expanded,cross_hits,"
               "outcomes,gpu_roots\n";
  for (int trial = 0; trial <= repeats; trial++)
    for (int j = 0; j < argc - 3; j++) {
      std::string mode = argv[3 + (j + trial) % (argc - 3)];
      bool hostMode = mode == "cpu" || mode == "cpuOffers" ||
                      mode == "pressure" || mode == "unit";
      int gpuRoots = 0;
      std::vector<int> results(n);
      unsigned long long work = 0, hits = 0;
      auto replay = [&](int i, const Node *nodes, unsigned count,
                        unsigned root = 0) {
        if (!count || !nodes[root].solved())
          return;
        Verifier v{{nodes, count}};
        std::ostringstream json;
        try {
          v.check(root, pos[i], clocks[i], json);
          results[i] = nodes[root].proof ? -1 : 1;
          if (n == 1 && trial == repeats && std::getenv("SAVE_PROOF")) {
            std::ofstream file(std::getenv("SAVE_PROOF"));
            if (!(file << json.str() << '\n'))
              throw std::runtime_error("write certificate");
          }
        } catch (const DrawRisk &) {
        }
      };
      auto start = Clock::now();
      std::vector<Node> estimates(n);
      auto solveOne = [&](int i, unsigned slots) {
        if (mode == "pressure" || mode.starts_with("scoutPressure") ||
            mode == "unit" || mode.starts_with("scoutUnit")) {
          auto &p = weighted[omp_get_thread_num()];
          bool unit = mode == "unit" || mode.starts_with("scoutUnit");
          p.solve(boards[i], slots, unit ? 1 : 6, 0, unit ? 0 : 3);
          estimates[i] = p.storage[0];
          replay(i, p.storage.get(), p.used);
          return p.worker.expanded;
        }
        auto &w = workers[omp_get_thread_num()];
        if (mode == "cpuOffers" || mode.starts_with("scoutOffer"))
          w.solve<true>(boards[i], slots, 1);
        else
          w.solve(boards[i], slots, 1);
        estimates[i] = w.storage[0];
        replay(i, w.storage.get(), std::min(slots, w.used.load()));
        unsigned long long expanded = 1;
        for (auto &a : w.workers)
          expanded += a.expanded;
        return expanded;
      };
      auto cpu = [&](int first, int step) {
#pragma omp parallel for schedule(dynamic, 1) reduction(+ : work)
        for (int i = first; i < n; i += step)
          work += solveOne(i, budget);
      };
      if (hostMode)
        cpu(0, 1);
      else {
        auto k = mode.find_first_of("0123456789");
        unsigned width = std::stoul(mode.substr(k));
        auto name = mode.substr(0, k);
        bool unified = name.starts_with("managed");
        bool zeroCopy = name.starts_with("compact");
        bool direct = name.starts_with("direct") || unified;
        if (direct || zeroCopy)
          name.erase(0, unified || zeroCopy ? 7 : 6);
        bool split = name == "even" || name == "odd";
        int step = split ? 2 : 1, offset = name == "odd",
            roots = (n + step - 1 - offset) / step;
        if (!roots)
          throw std::runtime_error("empty split");
        if ((name == "estimate" || name == "mix") && n > 4096)
          throw std::runtime_error("estimate owner overflow");
        bool queue = mode.starts_with("queue");
        bool scout = mode.starts_with("scout");
        unsigned deviceBudget = budget;
        int unresolved = 0;
        if (scout) {
          if (budget < 4096)
            throw std::runtime_error("scout budget too small");
          unsigned scoutSlots = budget / (name.ends_with("Deep")   ? 8
                                          : name.ends_with("Fast") ? 128
                                                                   : 32);
          deviceBudget -= scoutSlots;
#pragma omp parallel for schedule(dynamic, 1) reduction(+ : work)
          for (int i = 0; i < n; i++)
            work += solveOne(i, scoutSlots);
          for (int i = 0; i < n; i++)
            if (!results[i])
              order[unresolved++] = i;
          std::mt19937 rng(42 + trial);
          std::shuffle(order.begin(), order.begin() + unresolved, rng);
          auto score = [&](int i) -> double {
            const Node &v = estimates[i];
            if (name == "scoutRandom")
              return 0;
            if (name == "scoutRatio")
              return double(v.proof) / std::max(1u, v.disproof);
            if (name.find("Min") != std::string::npos)
              return std::min(v.proof, v.disproof);
            if (name == "scoutHard")
              return -double(v.proof);
            return v.proof;
          };
          // High scores go to the GPU first, low scores to DFPN.
          std::stable_sort(order.begin(), order.begin() + unresolved,
                           [&](int i, int j) { return score(i) > score(j); });
          int percent = name.ends_with("Wide")    ? 60
                        : name.ends_with("Tight") ? 40
                        : name.ends_with("Small") ? 30
                                                  : 50;
          roots = unresolved * percent / 100;
          for (int i = 0; i < roots; i++)
            ordered[i] = boards[order[i]];
          check(cudaMemset(states, 0, n * sizeof(State)));
          if (name == "scoutCpu")
            roots = 0;
          if (name.find("Skip") != std::string::npos) {
            unresolved -= roots;
            std::rotate(order.begin(), order.begin() + roots,
                        order.begin() + unresolved + roots);
            roots = 0;
          }
          if (roots) {
            check(cudaMemcpy(input, ordered.data(), roots * sizeof(Board),
                             cudaMemcpyHostToDevice));
            auto scoutKernel = batch<Backend::negamax, false>;
            if (name.ends_with("Bands"))
              scoutKernel = batch<Backend::bands, false>;
            if (name.ends_with("Material"))
              scoutKernel = batch<Backend::material, false>;
            if (name.ends_with("Counter"))
              scoutKernel = batch<Backend::counter, false>;
            if (name.ends_with("Early"))
              scoutKernel = batch<Backend::counter, 0, 4>;
            scoutKernel<<<roots, width>>>(input, states, tree, pending, lookup,
                                          deviceBudget, table, 1, 0);
            check(cudaGetLastError());
          }
        } else if (queue) {
          if (!width || width > 1024)
            throw std::runtime_error("invalid block count");
          std::iota(order.begin(), order.end(), 0);
          std::mt19937 rng(42 + trial);
          std::shuffle(order.begin(), order.end(), rng);
          unsigned maxGpu = n;
          if (name == "queueReserve")
            maxGpu = std::count_if(pos.begin(), pos.end(),
                                   [](const auto &p) { return p.ep < 0; });
          else if (name != "queuePush" && name != "queue")
            throw std::runtime_error("unknown queue");
          if (name != "queue")
            std::stable_partition(order.begin(), order.end(),
                                  [&](int i) { return pos[i].ep >= 0; });
          for (int i = 0; i < n; i++)
            ordered[i] = boards[order[n - 1 - i]];
          *claims = 0;
          check(cudaMemcpy(input, ordered.data(), n * sizeof(Board),
                           cudaMemcpyHostToDevice));
          check(cudaMemset(states, 0, n * sizeof(State)));
          consume<<<width, 128>>>(input, states, tree, pending, lookup, budget,
                                  claims, n, maxGpu);
          check(cudaGetLastError());
          int done = 0;
#pragma omp parallel reduction(+ : work, done)
          {
            while (true) {
              auto t = std::atomic_ref<unsigned>(*claims).fetch_add(
                  1, std::memory_order_relaxed);
              if ((t & 65535) + (t >> 16) >= unsigned(n))
                break;
              work += solveOne(order[t & 65535], budget);
              done++;
            }
          }
          check(cudaDeviceSynchronize());
          roots = n - done;
        } else {
          check(cudaMemcpy(input, boards.data(), n * sizeof(Board),
                           cudaMemcpyHostToDevice));
          check(cudaMemset(states, 0, n * sizeof(State)));
#ifdef FRONTIER_SERVICE
          bool reuse = std::getenv("FRONTIER_TT") != nullptr;
          if (reuse) check(cudaMemset(table, 0, slots * sizeof(Entry)));
#endif
          if (name == "shared" || name == "estimate" || name == "mix")
            check(cudaMemset(table, 0, slots * sizeof(Entry)));
          auto kernel = batch<Backend::counter, false>;
          if (name == "shared")
            kernel = batch<Backend::counter, true>;
          else if (name == "estimate")
            kernel = batch<Backend::negamax, 2>;
          else if (name == "mix")
            kernel = batch<Backend::counter, 2, 4>;
          else if (name == "early")
            kernel = batch<Backend::counter, 0, 4>;
          else if (name == "opening")
            kernel = batch<Backend::counter, 0, 2>;
          else if (name == "mid")
            kernel = batch<Backend::counter, 0, 8>;
          else if (name == "bands")
            kernel = batch<Backend::bands, false>;
          else if (name == "material")
            kernel = batch<Backend::material, false>;
          else if (name == "negamax" || split)
            kernel = batch<Backend::negamax, false>;
          else if (name != "counter")
            throw std::runtime_error("unknown policy");
#ifdef FRONTIER_SERVICE
          if (reuse) {
            if (name == "bands") kernel = batch<Backend::bands, true>;
            if (name == "material") kernel = batch<Backend::material, true>;
            if (name == "negamax") kernel = batch<Backend::negamax, true>;
            if (name == "counter") kernel = batch<Backend::counter, true>;
          }
#endif
          kernel<<<roots, width>>>(input, states,
                                   unified  ? managed
                                   : direct ? deviceView
                                            : tree,
                                   pending, lookup, budget, table, step,
                                   offset);
          check(cudaGetLastError());
        }
        gpuRoots = roots;
        if (scout) {
#pragma omp parallel for schedule(dynamic, 1) reduction(+ : work)
          for (int j = roots; j < unresolved; j++)
            work += solveOne(order[j], deviceBudget);
        }
        if (roots && direct) {
          if (split)
            cpu(1 - offset, 2);
          check(cudaDeviceSynchronize());
#pragma omp parallel for schedule(dynamic, 1)
          for (int i = 0; i < roots; i++)
            replay(i * step + offset, unified ? managed : mapped,
                   roots * budget, i * budget);
        } else if (roots) {
          packStrategy<<<roots, 128>>>(tree, zeroCopy ? compactDevice : packed,
                                       cap, sizes, deviceBudget);
          check(cudaGetLastError());
          if (split)
            cpu(1 - offset, 2);
          check(cudaMemcpy(counts.data(), sizes, roots * sizeof(unsigned),
                           cudaMemcpyDeviceToHost));
          for (int i = 0; i < roots; i++)
            if (counts[i]) {
              if (counts[i] > cap) {
#ifdef FRONTIER_SERVICE
                continue; // retry after every ordinary slice is on the host
#else
                throw std::runtime_error("certificate overflow");
#endif
              }
              if (zeroCopy)
                continue;
              proofs[i].resize(counts[i]);
              check(cudaMemcpy(proofs[i].data(), packed + size_t(i) * cap,
                               counts[i] * sizeof(Node),
                               cudaMemcpyDeviceToHost));
            }
#ifdef FRONTIER_SERVICE
          // Node::first is absolute in the original arena. Keep tree fixed
          // and repack only this root into the recycled export buffer.
          // Bound the CPU copy and never replay a truncated certificate.
          constexpr unsigned wide = cap < (1u << 20) / capacity
                                        ? cap * capacity : 1u << 20;
          for (int i = 0; i < roots; ++i) {
            if (counts[i] <= cap) continue;
            counts[i] = 0;
            if (!zeroCopy && wide > cap) {
              packStrategy<<<1, 128>>>(tree, packed, wide, sizes, deviceBudget,
                                       unsigned(i) * deviceBudget);
              check(cudaGetLastError());
              check(cudaMemcpy(&counts[i], sizes, sizeof(unsigned),
                               cudaMemcpyDeviceToHost));
              if (counts[i] && counts[i] <= wide) {
                proofs[i].resize(counts[i]);
                check(cudaMemcpy(proofs[i].data(), packed,
                                 counts[i] * sizeof(Node), cudaMemcpyDeviceToHost));
                std::cerr << "repacked root " << i << " nodes " << counts[i] << '\n';
                continue;
              }
              counts[i] = 0;
            }
            std::cerr << "unresolved oversized root " << i << '\n';
          }
#endif
#pragma omp parallel for schedule(dynamic, 1)
          for (int i = 0; i < roots; i++)
            replay(scout   ? order[i]
                   : queue ? order[n - 1 - i]
                           : i * step + offset,
                   zeroCopy ? compact + size_t(i) * cap : proofs[i].data(),
                   counts[i]);
        }
      }
      double ms =
          std::chrono::duration<double, std::milli>(Clock::now() - start)
              .count();
      if (!hostMode) {
        check(cudaMemcpy(stats.data(), states, n * sizeof(State),
                         cudaMemcpyDeviceToHost));
        if (mode.starts_with("queue")) {
          int actual = 0;
          for (auto &s : stats)
            actual += s.expanded != 0;
          if (actual != gpuRoots)
            throw std::runtime_error("lost or duplicate claim");
        }
        for (auto &s : stats) {
          work += s.expanded;
          hits += s.hits;
        }
      }
      std::string outcomes;
      for (int i = 0; i < n; i++) {
        if (results[i]) {
          if (known[i] && known[i] != results[i])
            throw std::runtime_error("contradiction");
          known[i] = results[i];
        }
        outcomes += results[i] ? (results[i] > 0 ? 'W' : 'L') : '?';
      }
      batchOutput << budget << "," << omp_get_max_threads() << "," << trial << ","
                << mode << ","
                << n - std::count(results.begin(), results.end(), 0) << ","
                << ms << "," << work << "," << hits << "," << outcomes << ","
                << gpuRoots << std::endl;
    }
  return 0;
}

#ifdef FRONTIER_SERVICE
#include "service.hpp"
#endif

#endif // ANTICHESS_BATCH_LIBRARY
