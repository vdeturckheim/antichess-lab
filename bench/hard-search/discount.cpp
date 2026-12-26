// Explore sibling overlap as a search heuristic on the existing layered
// DAG. Zero and infinity remain exclusively logical proof values.
#define main dag_reference_main
#include "../frontier/dag.cpp"
#ifdef GUIDED_ORDER
#include "../guidance/order.hpp"
#endif
#undef main
#ifdef FAIRY_ORDER
#include "../fairy/hints.hpp"
#endif
#ifdef HARD_SEED
#include "seed.hpp"
#define MERGE_LIBRARY
#include "../frontier/merge.cpp"
#include "strategy.hpp"
// Price the induced strategy graph before serializing a large tree.
// Keep exactly one record per emitted vertex and one per distinct board.
void trim(std::vector<Node> &proof, const Position &root) {
  std::vector<bool> seen(proof.size());
  auto insert = [&](auto &&self, U id, const Position &p) -> void {
    if (seen[id])
      return;
    seen[id] = true;
    bool win = !proof[id].proof;
    auto [it, added] = indexOf.try_emplace(key(p), pool.size());
    if (added)
      pool.push_back(State{p, win});
    else
      require(pool[it->second].win == win);
    for (U j = proof[id].first; j < proof[id].first + proof[id].count; ++j)
      self(self, j, play(p, proof[j].move));
  };
  insert(insert, 0, root);
  minimize();
  std::cerr << "#min " << pool.size() << " " << pool[0].cost << "\n";
  if (auto output = getenv("DAG_OUT")) {
    std::ofstream file(output);
    writeStrategy(file);
    file.close();
    if (!file)
      throw std::runtime_error("write");
  }
  if (pool[0].cost > 8000000 || (getenv("DAG_OUT") && getenv("DAG_ONLY")))
    throw DrawRisk{};
  proof.assign(1, {});
  std::vector<U> closed(pool.size(), ~0u);
  auto materialize = [&](auto &&self, U id, U out) -> void {
    if (closed[id] != ~0u) {
      Move mv = proof[out].move;
      proof[out] = proof[closed[id]];
      proof[out].move = mv;
      return;
    }
    auto &n = pool[id];
    U first = proof.size();
    proof[out].proof = n.win ? 0 : infinity;
    proof[out].disproof = n.win ? infinity : 0;
    proof[out].count = n.strategy.size();
    proof[out].first = first;
    proof.resize(first + n.strategy.size());
    for (auto edge : n.strategy) {
      require(pool[edge.to].cost < n.cost);
      proof[first].move = edge.m;
      self(self, edge.to, first++);
    }
    closed[id] = out;
  };
  materialize(materialize, 0, 0);
}
#endif
using Wide = uint64_t;
struct Mass {
  Wide sum = 0;
  U high = 0, runner = 0, divisor;
  Mass(U count, U prior, U k)
      : sum(Wide(count) * prior), high(count ? prior : 0),
        runner(count > 1 ? prior : 0), divisor(k) {}
  void add(U x) {
    sum += x;
    if (x >= high) {
      runner = high;
      high = x;
    } else if (x > runner)
      runner = x;
  }
  Wide part(Wide x) const { return (x + divisor - 1) / divisor; }
  Wide value() const { return high + part(sum - high); }
  // Parent is below 'delta'. Return the first replacement child PN
  // which reaches that threshold, keeping all other PNs unchanged.
  U threshold(U pn, U delta) const {
    if (delta == infinity)
      return infinity;
    Wide rest = sum - pn;
    U other = (high == pn ? runner : high);
    Wide tail = part(rest);
    if (Wide(other) + tail < delta)
      return U(delta - tail);
    return U(Wide(delta - other - 1) * divisor + 1 - (rest - other));
  }
};
struct Discount : Dag {
  using Dag::Dag;
  U k = 2;
#ifdef HARD_SEED
  graft::View pool;
  // When the same live vertex or immutable pool node occurs on
  // multiple paths, store its outgoing edges once. The strict verifier
  // still checks *every* occurrence with its actual path and clock.
  bool memo = getenv("REPACK");
  std::unordered_map<uint64_t, U> emitted;
  bool share(uint64_t key, U out) {
    if (!memo)
      return false;
    auto found = emitted.find(key);
    if (found == emitted.end())
      return false;
    Move incoming = proof[out].move;
    proof[out] = proof[found->second];
    proof[out].move = incoming;
    return true;
  }
  // Imported subtrees stay outside the live search graph. Expand them only
  // while exporting the chosen strategy, then replay with the true history.
  void unpack(U source, U out, U depth, bool win) {
    if (depth >= 256 || proof.size() > 16000000)
      throw DrawRisk{};
    if (share((1ull << 32) + source, out))
      return;
    if (source >= pool.head->count)
      throw std::runtime_error("pool index");
    auto &entry = pool.nodes[source];
    if (entry.count > MaxMoves || entry.first > pool.head->count ||
        entry.count > pool.head->count - entry.first)
      throw std::runtime_error("pool range");
    U base = proof.size();
    proof[out].first = base;
    proof[out].count = entry.count;
    proof[out].proof = win ? 0 : infinity;
    proof[out].disproof = win ? infinity : 0;
    proof.resize(base + entry.count);
    for (U j = 0; j < entry.count; j++) {
      uint16_t word = pool.nodes[entry.first + j].move;
      proof[base + j].move = {uint8_t(word & 63), uint8_t((word >> 6) & 63),
                              uint8_t((word >> 12) & 7)};
      unpack(entry.first + j, base + j, depth + 1, !win);
    }
    if (memo)
      emitted.try_emplace((1ull << 32) + source, out);
  }
  void extract(U id, U out, U depth) {
    if (depth >= 256 || proof.size() > 16000000)
      throw DrawRisk{};
    if (share(id, out))
      return;
    auto &n = nodes[id];
    if (n.pending == graft::marker) {
      unpack(n.head, out, depth, !n.pn);
      return;
    }
    if ((n.pn && n.dn) || (n.pn && n.pending))
      throw std::runtime_error("open");
    proof[out].proof = n.pn ? infinity : 0;
    proof[out].disproof = n.dn ? infinity : 0;
    U picks[MaxMoves], k = 0;
    for (U a = n.head; a; a = arcs[a].next) {
      if (!n.pn && nodes[arcs[a].dest].dn)
        continue;
      picks[k++] = a;
      if (!n.pn)
        break;
    }
    U base = proof.size();
    proof[out].first = base;
    proof[out].count = k;
    proof.resize(base + k);
    for (U i = 0; i < k; i++) {
      auto &a = arcs[picks[k - i - 1]];
      proof[base + i].move = a.move;
      extract(a.dest, base + i, depth + 1);
    }
    if (memo)
      emitted.try_emplace(id, out);
  }
#endif
#ifdef HARD_CLOSED
  // Keep exact boards for target wins only. A completed strategy enters
  // this cache only after all its dependencies have been closed. Never
  // transfer a cutoff, refutation or partial result across quiet layers.
  std::unique_ptr<CacheEntry[]> closed;
  U closedBits = 0, order = 0;
  size_t shared = 0;
  void remember(U id, const Board &b) {
    auto &n = nodes[id];
    if (closed && !(U(b.turn) == target ? n.pn : n.dn))
      closed[graft::address(b, closedBits)] = {b, id, 0};
  }
  U find(const Board &b, U depth, U pn, U dn) {
    if (closed) {
      auto &e = closed[graft::address(b, closedBits)];
      if (e.id && !std::memcmp(&e.board, &b, sizeof b)) {
        ++shared;
        return e.id;
      }
    }
    return Dag::find(b, depth, pn, dn);
  }
  void permute(const Board &b, MoveBuffer<MaxMoves> &moves, [[maybe_unused]] U layer) const {
    if (!order) {
#ifdef FAIRY_ORDER
      fairy::rank(b, moves);
#endif
      return;
    }
    U state = (graft::address(b, 31) ^ order) | 1;
    for (int i = moves.count - 1; i > 0; --i) {
      state ^= state << 13;
      state ^= state >> 17;
      state ^= state << 5;
      std::swap(moves.moves[i], moves.moves[state % U(i + 1)]);
    }
#ifdef GUIDED_ORDER
    guidance::rank(b, moves, layer);
#endif
#ifdef FAIRY_ORDER
    fairy::rank(b, moves);
#endif
  }
#endif
  size_t saturated = 0;
  void search(U id, const Board &b, U phi, U delta, U layer, U depth) {
    if (depth >= 256 || ++visits > size_t(cap) * 20) {
      stop = true;
      return;
    }
    auto &n = nodes[id];
    if (!n.pn || !n.dn)
      return;
#ifdef HARD_SEED
    if (!n.head && !n.pending && pool.head) {
      if (auto source = pool.find(b)) {
        n = U(b.turn) == target ? Vertex{0, infinity, source, graft::marker}
                   : Vertex{infinity, 0, source, graft::marker};
        return;
      }
    }
#endif
    if (layer >= limit) {
      n = U(b.turn) == target ? Vertex{infinity, 0, 0, 0}
                              : Vertex{0, infinity, 0, 0};
      ++cut;
      return;
    }
    MoveBuffer<MaxMoves> moves;
    bool ready = false;
    U us = shedCost(b.side[b.turn], scale),
      them = shedCost(b.side[1 - b.turn], scale);
    if (!n.head && !n.pending) {
      expand(b, tables, moves);
#ifdef HARD_CLOSED
      permute(b, moves, layer);
#endif
      ready = true;
      ++expanded;
      if (moves.count <= 0) {
        n = moves.count < 0 ? Vertex{infinity, 0, 0, 0}
                            : Vertex{0, infinity, 0, 0};
        return;
      }
      if (moves.count > MaxMoves)
        throw std::runtime_error("moves");
      generated += moves.count;
      n.pending = moves.count;
    }
    while (!stop) {
      U best = n.pending ? us : infinity,
        second = n.pending > 1 ? us : infinity, choice = 0;
      Mass mass(n.pending, them, k);
      for (U a = n.head; a; a = arcs[a].next) {
        auto &v = nodes[arcs[a].dest];
        if (v.dn <= best) {
          second = best;
          best = v.dn;
          choice = a;
        } else
          second = smaller(second, v.dn);
        mass.add(v.pn);
      }
      if (!best || !mass.sum) {
        n.pn = !best ? 0 : infinity;
        n.dn = !best ? infinity : 0;
#ifdef HARD_CLOSED
#ifdef HARD_FREEZE
        // Freeze the exact witness at first settlement. Looking for
        // *any* winning child later can pick a newly closed back-edge.
        if (!best) {
          n.head = choice;
          arcs[choice].next = 0;
        }
#endif
        remember(id, b);
#endif
        return;
      }
      if (best == infinity)
        throw std::logic_error("missing choice");
      n.pn = best;
      Wide sum = mass.value();
      if (sum >= infinity)
        ++saturated;
      n.dn = U(std::min<Wide>(sum, infinity - 1));
      if (best >= phi || n.dn >= delta)
        return;
      if (!choice) {
        if (used == cap) {
          stop = true;
          return;
        }
        if (!ready) {
          expand(b, tables, moves);
#ifdef HARD_CLOSED
          permute(b, moves, layer);
#endif
          ready = true;
        }
        auto m = moves.moves[moves.count - n.pending--];
        choice = ++used;
        arcs[choice] = {find(b.after(m), next(b, m, layer), them, us), n.head,
                        m};
        n.head = choice;
        continue;
      }
      auto &a = arcs[choice];
      U child = nodes[a.dest].pn;
      U threshold = mass.threshold(child, delta);
      if (threshold <= child)
        throw std::logic_error("stalled threshold");
      search(a.dest, b.after(a.move), threshold,
             smaller(phi, second + 1 + (slack ? second / slack : 0)),
             next(b, a.move, layer), depth + 1);
    }
  }
};
void checkThresholds() {
  for (U k : {1u, 2u, 3u, 4u, 8u}) {
    for (U a = 0; a < 12; a++)
      for (U b = 0; b < 12; b++)
        for (U c = 0; c < 12; c++) {
          Mass m(2, a, k);
          m.add(b);
          m.add(c);
          for (U threshold = m.value() + 1; threshold < 55; threshold++) {
            U x = m.threshold(c, threshold);
            Mass below(2, a, k), at(2, a, k);
            below.add(b);
            below.add(x - 1);
            at.add(b);
            at.add(x);
            if (x <= c || below.value() >= threshold || at.value() < threshold)
              throw std::logic_error("inverse");
          }
        }
    Mass huge(0, 0, k);
    for (int j = 0; j < 120; j++)
      huge.add(infinity - 1);
    if (huge.value() <= infinity ||
        huge.threshold(infinity - 1, infinity) != infinity)
      throw std::logic_error("saturation");
  }
}
int main(int argc, char **argv) try {
  if (argc == 2 && std::string_view(argv[1]) == "--test") {
    checkThresholds();
    return 0;
  }
  if (argc != 6)
    throw std::runtime_error(
        "discount slots cache_bits scale slack out.json < fen");
  U cap = std::stoul(argv[1]), bits = std::stoul(argv[2]),
    scale = std::stoul(argv[3]), slack = std::stoul(argv[4]);
  if (!cap || cap > 2000000000 || bits > 26 || !bits || scale > 32)
    throw std::runtime_error("args");
  U limit = 100, k = 2;
  if (auto depth = getenv("BLACK_DEPTH"))
    limit = std::stoul(depth);
  if (auto div = getenv("DISCOUNT"))
    k = std::stoul(div);
  if (!limit || limit > 200 || k == 0 || k > 128)
    throw std::runtime_error("limits");
  std::string fen, s;
  std::getline(std::cin, fen);
  auto p = parse(fen);
  int clock;
  std::istringstream in(fen);
  if (!(in >> s >> s >> s >> s >> clock) || clock < 0)
    throw std::runtime_error("clock");
  U target = p.side;
  if (auto color = getenv("TARGET_COLOR"))
    target = std::string(color) == "white" ? 0 : 1;
  auto t = Clock::now();
  Discount d(cap, bits, scale, slack, target, limit);
  d.k = k;
#ifdef HARD_SEED
  if (auto path = getenv("POOL")) {
    d.pool.open(path, target == 1);
  }
#endif
#ifdef HARD_CLOSED
  if (auto cb = getenv("CLOSED_BITS")) {
    d.closedBits = std::stoul(cb);
    if (d.closedBits < 1 || d.closedBits > 25)
      throw std::runtime_error("closed bits");
    d.closed.reset(new CacheEntry[1u << d.closedBits]{});
  }
  if (auto seed = getenv("MOVE_ORDER"))
    d.order = std::stoul(seed);
#endif
#ifdef FAIRY_ORDER
  if (auto path = getenv("FAIRY_PV")) fairy::load(p, path);
#endif
  d.search(1, Board(p), infinity, infinity, 0, 0);
#ifdef FAIRY_ORDER
  std::cerr << "#fairy " << fairy::hits << "\n";
#endif
#ifdef GUIDED_ORDER
  std::cerr << "#guidance " << guidance::ranked << " " << guidance::evaluated << "\n";
#endif
  auto end = Clock::now();
  auto &n = d.nodes[1];
  size_t checked = 0;
  std::string result = "unknown";
  std::ostringstream proof;
  if (!d.stop && !(target == U(p.side) ? n.pn : n.dn))
    try {
      d.extract(1, 0, 0);
      std::cerr << "#prefold " << d.proof.size() << "\n";
#ifdef HARD_SEED
      if (d.memo)
        trim(d.proof, p);
      else
#endif
        Fold{d.proof, {}}.visit(0, p);
      Verifier v{d.proof};
      v.check(0, p, clock, proof);
      checked = v.checked;
      result = n.pn ? "loss" : "win";
    } catch (const DrawRisk &) {
      std::cerr << "#rejected " << d.proof.size() << "\n";
      result = "rejected";
    }
  auto done = Clock::now();
  if (checked) {
    std::ofstream file(argv[5]);
    file << proof.view() << '\n';
    file.close();
    if (!file)
      throw std::runtime_error("write");
  }
#ifdef HARD_SEED
  std::cerr << "#imports " << d.pool.hits << "\n";
#endif
#ifdef HARD_CLOSED
  std::cerr << "#shared " << d.shared << "\n";
#endif
  std::cerr << "#saturated " << d.saturated << "\n";
  std::cout << std::fixed << std::setprecision(6) << result << "," << checked
            << "," << d.expanded << "," << d.used << "," << d.generated << ","
            << d.hits << "," << std::chrono::duration<double>(end - t).count()
            << "," << std::chrono::duration<double>(done - t).count() << ","
            << n.pn << "," << n.dn << "," << d.cut << "," << d.visits << "\n";
  return 0;
} catch (const std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
