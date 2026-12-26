#include "board.hpp"
#include <cuda_runtime.h>
#define CERT_LIBRARY
#include "check-dag.cpp"
#include <chrono>
#include <cstdlib>
#include <cstring>
#include <filesystem>
#include <map>
#include <numeric>
#include <random>
#include <set>
using namespace anti;
using namespace std;
using Key = unsigned long long;
using U = unsigned;
const U bad = ~0u;
#define CK(x)                                                                  \
  do {                                                                         \
    auto rc = (x);                                                             \
    if (rc != cudaSuccess)                                                     \
      throw runtime_error(cudaGetErrorString(rc));                             \
  } while (0)
HD inline Key hashK(Key z) {
  z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9ULL;
  z = (z ^ (z >> 27)) * 0x94d049bb133111ebULL;
  return z ^ (z >> 31);
}
// A base-769 digit is a color, piece type and square (1..768).
// Side and en passant use a nonzero prefix (1..18). For six pieces,
// 19*769^6 fits comfortably in uint64. Sort by piece and source square.
HD inline Key encode(const Board &b) {
  Key k = 1 + b.turn + 2 * (b.ep < 0 ? 0 : (b.ep & 7) + 1);
  for (int t = Pawn; t <= King; t++)
    for (Bits x = b.pieces[t]; x; x &= x - 1) {
      int s = low(x);
      k = k * 769 + 12 * s + t + 6 * bool(b.side[1] & bit(s));
    }
  return k;
}
__device__ inline Board decode(Key k) {
  Board b{};
  while (k >= 769) {
    int a = int(k % 769) - 1;
    k /= 769;
    Bits m = bit(a / 12);
    b.side[a % 12 >= 6] |= m;
    b.pieces[1 + a % 6] |= m;
  }
  b.turn = int(k - 1) & 1;
  int file = int(k - 1) / 2;
  b.ep = file ? file - 1 + (b.turn ? 16 : 40) : -1;
  return b;
}
struct Slot {
  Key key;
  U status, offset;
};
struct Counts {
  U n, edges, miss, changed;
};
// Offline proofs contribute exact board keys. Each selected edge decreases
// height even when the same state was encountered in multiple certificates.
struct Seed {
  Key key = 0;
  U rank = 0;
  Move m{};
};
struct Archive {
  Seed *p = nullptr;
  U mask = 0;
  HD const Seed *get(Key k) const {
    if (!p)
      return nullptr;
    U i = U(hashK(k)) & mask;
    for (U j = 0; j < 96; ++j, i = (i + 1) & mask) {
      if (p[i].key == k)
        return p + i;
      if (!p[i].key)
        return nullptr;
    }
    return nullptr;
  }
};
Archive ingest(const string &tasks, const vector<string> &dirs) {
  U n = 1u << (getenv("LEAVES_CACHE") ? 27 : 24);
  Archive a{nullptr, n - 1};
  CK(cudaMallocManaged(&a.p, n * sizeof(Seed)));
  CK(cudaMemset(a.p, 0, n * sizeof(Seed)));
  CK(cudaDeviceSynchronize());
  if (tasks.empty())
    return a;
  ifstream file(tasks);
  string line;
  U entries = 0, certs = 0;
  if (!file)
    throw runtime_error("seed tasks");
  while (getline(file, line)) {
    istringstream row(line);
    string id, fen, word;
    int quiet;
    if (!(row >> id) || id.find_first_not_of("0123456789") != string::npos)
      throw runtime_error("seed ID");
    getline(row, fen);
    istringstream fs(fen);
    if (!(fs >> word >> word >> word >> word >> quiet))
      throw runtime_error("seed clock");
    Position b = parse(fen);
    if (count_if(begin(b.squares), end(b.squares),
                 [](int x) { return x != 0; }) > 6)
      throw runtime_error("seed material");
    for (const auto &dir : dirs) {
      ifstream src(dir + "/" + id + ".dag");
      if (!src)
        continue;
      cert::Replay verify{src};
      try {
        verify.verify(b, quiet);
      } catch (const exception &e) {
        cerr << "Skipping seed " << id << " " << e.what() << '\n';
        continue;
      }
      ++certs;
      for (auto &[key, node] : verify.states) {
        Position q;
        memcpy(&q, key.data(), sizeof(q));
        Key k = encode(Board(q));
        U i = U(hashK(k)) & a.mask;
        for (U j = 0; j < 96; ++j, i = (i + 1) & a.mask) {
          Seed &s = a.p[i];
          if (s.key && s.key != k)
            continue;
          if (!s.key)
            ++entries;
          if (!s.key || s.rank > U(node.height + 1))
            s = {k, U(node.height + 1), node.choice};
          break;
        }
      }
    }
  }
  cerr << "seeded " << certs << " proofs, " << entries << " states\n";
  return a;
}
struct G {
  Archive prior;
  bool tactical = false;
  U funnel = 0;
  Slot *t;
  U *q, *e;
  Counts *c;
  Tables *lut;
  U mask, maxn, maxe, width, seed;
  __device__ U intern(Key k) {
    U i = U(hashK(k)) & mask;
    for (int probe = 0; probe < 96; probe++, i = (i + 1) & mask) {
      Key prev = atomicCAS(&t[i].key, 0ULL, k);
      if (prev == k)
        return i;
      if (!prev) {
        U s = atomicAdd(&c->n, 1U);
        if (s < maxn)
          q[s] = i;
        return i;
      }
    }
    atomicAdd(&c->miss, 1U);
    return bad;
  }
  U find(Key k) const {
    U i = U(hashK(k)) & mask;
    for (int p = 0; p < 96; p++, i = (i + 1) & mask)
      if (t[i].key == k)
        return i;
    return bad;
  }
};
__global__ void insert(G g, Key *keys, U n) {
  U i = blockIdx.x * blockDim.x + threadIdx.x;
  if (i < n)
    g.intern(keys[i]);
}
HD inline U moveAt(U i, U n, Key k, U seed) {
  return (i + U(hashK(k + seed)) % n) % n;
}
// Restrict only Black's OR nodes. Favor an offered capture leaving
// White few replies. The array verifier independently checks the result.
HD inline void offers(const Board &b, const Tables &t, const Move *ms, U n,
                      Key k, U s, U *order) {
  U best[4] = {~0u, ~0u, ~0u, ~0u};
  for (U i = 0; i < n; ++i) {
    U x = moveAt(i, n, k, s);
    Board next = b.after(ms[x]);
    MoveBuffer<1> replies;
    expand(next, t, replies);
    U score = 300;
    if (replies.count > 0) {
      U to = replies.moves[0].to;
      bool capture = (next.side[1] & bit(to)) ||
                     (int(to) == next.ep &&
                      (next.pieces[Pawn] & bit(replies.moves[0].from)));
      score = (capture ? 0 : 150) + replies.count;
    }
    for (int j = 0; j < 4; j++)
      if (score < best[j]) {
        U a = best[j];
        best[j] = score;
        score = a;
        U y = order[j];
        order[j] = x;
        x = y;
      }
  }
}
template <bool useOffers> __global__ void expandGraph(G g, U lo, U hi) {
  U i = lo + blockDim.x * blockIdx.x + threadIdx.x;
  if (i >= hi)
    return;
  auto &slot = g.t[g.q[i]];
  Key k = slot.key;
  if (auto z = g.prior.get(k)) {
    slot.status = (z->rank << 8) | 254;
    return;
  }
  auto b = decode(k);
  MoveBuffer<144> moves;
  expand(b, *g.lut, moves);
  if (moves.count <= 0) {
    if ((moves.count == 0) == bool(b.turn))
      slot.status = 511;
    return;
  }
  if (moves.count > 144)
    return;
  U n = moves.count, m = b.turn && g.width && n > g.width ? g.width : n;
  // Reserve queue capacity for narrow continuations beyond the wide horizon.
  // At the final boundary, inspect only prior and terminal values.
  if (g.funnel >= 3)
    return;
  if (g.funnel) {
    U lim = g.funnel == 1 ? 3 : 1;
    if (!b.turn && m > lim)
      return;
    m = min(m, lim);
  }
  U base = atomicAdd(&g.c->edges, m + 1);
  if (base + m >= g.maxe)
    return;
  slot.offset = base | (U(b.turn) << 31);
  g.e[base] = m;
  U order[4]{};
  if constexpr (useOffers)
    if (b.turn && m < n) {
      slot.offset |= 1U << 30;
      offers(b, *g.lut, moves.moves, n, k, g.seed, order);
    }
  for (U j = 0; j < m; j++) {
    U x = b.turn ? moveAt(j, n, k, g.seed) : j;
    if constexpr (useOffers)
      if (b.turn && m < n)
        x = order[j];
    g.e[base + j + 1] = g.intern(encode(b.after(moves.moves[x])));
  }
}
// Monotone attractor. Only rank-decreasing edges can ever close a root.
__global__ void prove(G g, U lo, U hi) {
  U i = lo + blockDim.x * blockIdx.x + threadIdx.x;
  if (i >= hi)
    return;
  auto &s = g.t[g.q[i]];
  U p = s.offset & 0x3fffffffU;
  if (!p || atomicAdd(&s.status, 0U))
    return;
  U n = g.e[p];
  bool black = (s.offset >> 31) != 0;
  U height = black ? 1000 : 0, choice = 0;
  for (U j = 0; j < n; j++) {
    U to = g.e[p + 1 + j];
    U h = to == bad ? 0 : atomicAdd(&g.t[to].status, 0U) >> 8;
    if (!black) {
      if (!h)
        return;
      height = max(height, h);
    } else if (h && h < height) {
      height = h;
      choice = j;
    }
  }
  if (height >= 511)
    return;
  atomicExch(&s.status, ((height + 1) << 8) | choice);
  atomicAdd(&g.c->changed, 1U);
}
// Only after propagation completes. A memo entry may help the next
// batch, but never certifies a result. Even cache hits must supply a full
// decreasing-rank strategy to the independent array-board verifier.
__global__ void remember(G g, U n, U *used, U cap) {
  U i = blockDim.x * blockIdx.x + threadIdx.x;
  if (i >= n)
    return;
  auto &s = g.t[g.q[i]];
  U a = s.status;
  if (!a || (a & 255) == 254)
    return;
  Key k = s.key;
  Move x{};
  if ((a & 255) != 255 && (s.offset >> 31)) {
    Board b = decode(k);
    MoveBuffer<144> m;
    expand(b, *g.lut, m);
    if (m.count <= 0 || m.count > 144)
      return;
    U j = moveAt(a & 255, m.count, k, g.seed);
    if (s.offset & (1U << 30)) {
      U order[4]{};
      offers(b, *g.lut, m.moves, m.count, k, g.seed, order);
      j = order[a & 255];
    }
    x = m.moves[j];
  }
  // No prior lookup until next batch. Capacity and probe failures
  // can only cause incomplete exports, which are always discarded.
  if (atomicAdd(used, 1u) >= cap)
    return;
  U idx = U(hashK(k)) & g.prior.mask;
  for (int j = 0; j < 96; j++, idx = (idx + 1) & g.prior.mask) {
    auto &z = g.prior.p[idx];
    Key prev = atomicCAS(&z.key, 0ULL, k);
    if (!prev) {
      z.rank = a >> 8;
      z.m = x;
      return;
    }
    if (prev == k)
      return;
  }
}
struct Writer {
  G g;
  set<Key> seen;
  ofstream out;
  Writer(G g, string path) : g(g), out(path) {}
  void walk(Position b, U upper, bool prior = false) {
    Board z(b);
    Key k = encode(z);
    U id = g.find(k);
    U a = prior || id == bad ? 0 : g.t[id].status;
    prior = prior || ((a & 255) == 254);
    const Seed *saved = prior ? g.prior.get(k) : nullptr;
    if (prior && saved)
      a = (saved->rank << 8) | 254;
    if ((prior && !saved) || !a || (a >> 8) >= upper)
      throw runtime_error("rank");
    // Never infer a draw from a missing position. The caller discards
    // partial streams, rank failures and all failed clock or cycle checks.
    if (!seen.insert(k).second)
      return;
    if (seen.size() > 2000000)
      throw runtime_error("export cap");
    if ((a & 255) == 255 || (saved && saved->rank == 1))
      return;
    if (b.side) {
      MoveBuffer<144> m;
      expand(z, tables, m);
      if (m.count <= 0 || m.count > 144)
        throw runtime_error("count");
      U j = moveAt(a & 255, m.count, k, g.seed);
      if (!saved && (g.t[id].offset & (1U << 30))) {
        U order[4]{};
        offers(z, tables, m.moves, m.count, k, g.seed, order);
        j = order[a & 255];
      }
      Move x = saved ? saved->m : m.moves[j];
      out << cert::code(x) << '\n';
      walk(play(b, x), a >> 8, prior);
    } else {
      auto m = legal(b);
      sort(m.items, m.items + m.count,
           [](Move a, Move b) { return cert::code(a) < cert::code(b); });
      for (int j = 0; j < m.count; j++)
        walk(play(b, m.items[j]), a >> 8, prior);
    }
  }
};
struct Root {
  string id, fen;
  Position b;
  int clock;
};
template <typename T> void alloc(T *&p, size_t n) {
  CK(cudaMalloc(&p, n * sizeof(T)));
}
int main(int argc, char **argv) try {
  if (argc != 7 && argc < 9)
    throw runtime_error("shoot bits width seed batchSize rounds dir [tasks "
                        "seed-dir...] < tasks");
  U bits = stoul(argv[1]), width = stoul(argv[2]), seed = stoul(argv[3]),
    batch = stoul(argv[4]), rounds = stoul(argv[5]);
  string dir = argv[6];
  if (bits < 17 || bits > 27 || !batch || batch > 100000)
    throw runtime_error("size");
  bool funnel = getenv("LEAVES_FUNNEL");
  U size = 1U << bits;
  G g{};
  g.tactical = width > 0 && width <= 4 && getenv("LEAVES_TACTICAL");
  g.width = width;
  g.seed = seed;
  g.mask = size - 1;
  g.maxn = size * 3 / 4;
  g.maxe = 6 * g.maxn;
  CK(cudaMallocManaged(&g.t, size * sizeof(Slot)));
  alloc(g.q, g.maxn);
  alloc(g.e, g.maxe);
  alloc(g.lut, 1);
  alloc(g.c, 1);
  Key *keys;
  alloc(keys, batch);
  CK(cudaMemcpy(g.lut, &tables, sizeof(Tables), cudaMemcpyHostToDevice));
  filesystem::create_directories(dir);
  vector<Root> roots;
  string line;
  while (getline(cin, line)) {
    istringstream s(line);
    Root r;
    string z;
    if (!(s >> r.id))
      continue;
    if (r.id.find_first_not_of("0123456789") != string::npos)
      throw runtime_error("bad id");
    getline(s, r.fen);
    istringstream fields(r.fen);
    if (!(fields >> z >> z >> z >> z >> r.clock))
      throw runtime_error("clock");
    r.b = parse(r.fen);
    if (count_if(begin(r.b.squares), end(r.b.squares),
                 [](int x) { return x != 0; }) > 6)
      throw runtime_error("six pieces maximum");
    if (!filesystem::exists(dir + "/" + r.id + ".dag"))
      roots.push_back(r);
  }
  Archive host;
  bool memo = getenv("LEAVES_CACHE");
  U *used = nullptr, filled = 0, cap = 1u << 26;
  if (memo) {
    alloc(used, 1);
    CK(cudaMemset(used, 0, sizeof(U)));
  }
  if (argc >= 9)
    host = ingest(argv[7], vector<string>(argv + 8, argv + argc));
  else if (memo)
    host = ingest("", {});
  g.prior = host;
  mt19937 rng(seed);
  shuffle(roots.begin(), roots.end(), rng);
  for (size_t st = 0; st < roots.size(); st += batch) {
    auto start = chrono::steady_clock::now();
    U nr = min<size_t>(batch, roots.size() - st);
    vector<Key> packed;
    for (U i = 0; i < nr; i++)
      packed.push_back(encode(Board(roots[st + i].b)));
    CK(cudaMemset(g.t, 0, size * sizeof(Slot)));
    Counts h{0, 1, 0, 0};
    CK(cudaMemcpy(g.c, &h, sizeof h, cudaMemcpyHostToDevice));
    CK(cudaMemcpy(keys, packed.data(), nr * sizeof(Key),
                  cudaMemcpyHostToDevice));
    insert<<<(nr + 127) / 128, 128>>>(g, keys, nr);
    CK(cudaMemcpy(&h, g.c, sizeof h, cudaMemcpyDeviceToHost));
    g.funnel = 0;
    U lo = 0, hi = h.n;
    vector<pair<U, U>> layers;
    while (lo < hi && layers.size() < 120) {
      U stop = min(hi, lo + size / 16);
      if (funnel) {
        U pct = max(U(100ULL * h.n / g.maxn), U(100ULL * h.edges / g.maxe));
        g.funnel = (pct >= 44) + (pct >= 74) + (pct >= 96);
        if (g.funnel == 0)
          stop = min(stop, lo + size / 64);
        if (g.funnel >= 1)
          stop = min(stop, lo + size / 32);
      }
      if (g.tactical || g.funnel)
        expandGraph<true><<<(stop - lo + 127) / 128, 128>>>(g, lo, stop);
      else
        expandGraph<false><<<(stop - lo + 127) / 128, 128>>>(g, lo, stop);
      CK(cudaMemcpy(&h, g.c, sizeof h, cudaMemcpyDeviceToHost));
      layers.emplace_back(lo, stop);
      lo = stop;
      if (h.n >= g.maxn || h.edges >= g.maxe) {
        if (!funnel)
          break;
        hi = min(h.n, g.maxn);
        continue;
      }
      if (lo == hi)
        hi = h.n;
    }
    U it = 0, total = 0;
    for (; it < rounds;) {
      CK(cudaMemset(&g.c->changed, 0, sizeof(U)));
      for (auto l = layers.rbegin(); l != layers.rend(); ++l)
        prove<<<(l->second - l->first + 255) / 256, 256>>>(g, l->first,
                                                           l->second);
      CK(cudaMemcpy(&h, g.c, sizeof h, cudaMemcpyDeviceToHost));
      it++;
      total += h.changed;
      if (!h.changed)
        break;
    }
    if (memo && filled < cap) {
      remember<<<(lo + 127) / 128, 128>>>(g, lo, used, cap);
      CK(cudaMemcpy(&filled, used, sizeof(U), cudaMemcpyDeviceToHost));
    }
    double secs =
        chrono::duration<double>(chrono::steady_clock::now() - start).count();
    U solved = 0;
    for (U i = 0; i < nr; i++) {
      auto &r = roots[st + i];
      U id = g.find(packed[i]);
      string path = dir + "/" + r.id;
      if (id != bad && g.t[id].status)
        try {
          {
            Writer w(g, path + ".tmp");
            w.g.prior = host;
            w.walk(r.b, 512);
            w.out.close();
            if (!w.out)
              throw runtime_error("write");
          }
          ifstream in(path + ".tmp");
          cert::Replay v{in};
          auto s = v.verify(r.b, r.clock);
          ofstream result(path + ".stats");
          result << (r.b.side ? "win" : "loss") << ',' << s.size << ','
                 << v.states.size() << ',' << v.choices << ',' << s.height
                 << ',' << v.maxQuiet << '\n';
          result.close();
          filesystem::rename(path + ".tmp", path + ".dag");
          solved++;
        } catch (const exception &e) {
          cerr << r.id << " rejected " << e.what() << '\n';
        }
    }
    cout << st << ',' << nr << ',' << lo << ',' << h.n << ',' << h.edges << ','
         << h.miss << ',' << it << ',' << total << ',' << solved << ',' << secs
         << endl;
  }
  if (memo)
    cerr << "memo attempts " << filled << " cap " << cap << "\n";
  if (host.p)
    CK(cudaFree(host.p));
  return 0;
} catch (const exception &e) {
  cerr << e.what() << '\n';
  return 1;
}
