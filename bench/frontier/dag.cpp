// Bounded DFPN on a layered directed acyclic graph. Equal positions
// at equal ply share live bounds. The final tree must pass strict replay.
#include "../../src/fen.hpp"
#include "../../src/proof.hpp"
#include <fstream>
#include <iomanip>
#include <unordered_map>
using namespace anti;
using U = unsigned;
#ifdef WIDE_DFPN
using Bound = uint64_t;
constexpr Bound ceilingPN = Bound(1) << 60;
#else
using Bound = unsigned;
constexpr Bound ceilingPN = anti::infinity;
#endif
// Reuse the first completed strategy at each position. Its outgoing
// links go to already completed states, so every reused link decreases
// completion order. Preserve the incoming move of each occurrence.
struct Fold {
  std::vector<Node> &proof;
  std::unordered_map<std::string, U> closed;
  void visit(U id, const Position &p) {
    auto &item = proof[id];
    std::string key(reinterpret_cast<const char *>(&p), sizeof p);
    if (auto found = closed.find(key); found == closed.end()) {
      for (U i = item.first; i < item.first + item.count; i++)
        visit(i, play(p, proof[i].move));
    }
    auto [pos, inserted] = closed.try_emplace(key, id);
    if (!inserted) {
      auto &first = proof[pos->second];
      if (first.proof != item.proof)
        throw std::runtime_error("polarity");
      item.first = first.first;
      item.count = first.count;
    }
  }
};
struct Vertex {
  Bound pn, dn;
  U head, pending;
};
struct Arc {
  U dest, next;
  Move move;
};
using Clock = std::chrono::steady_clock;
#ifdef FORTRESS_SEARCH
bool fortress(const Board &);
#endif
struct Dag {
  // Equal progress with equal quiet length is acyclic. A capture reduces
  // total material. At fixed material, promotions reduce the pawn count.
  // Other pawn moves decrease total distance to promotion. Only quiet
  // non-pawn moves preserve all three and those advance the layer.
#ifdef BAN_CYCLE
  Board trail[256]{};
#endif
  bool reset = std::getenv("RESET_LAYER");
  U next(const Board &b, Move m, U layer) const {
    if (reset &&
        ((b.pieces[Pawn] & bit(m.from)) || (b.side[1 - b.turn] & bit(m.to))))
      return 1;
    return layer + 1;
  }
  std::unique_ptr<Vertex[]> nodes;
  std::unique_ptr<Arc[]> arcs;
  std::unique_ptr<CacheEntry[]> tt;
  U cap, bits, scale, slack, target, limit, used = 1, nodesUsed = 1;
  size_t visits = 0, expanded = 0, hits = 0, generated = 1, cut = 0;
  bool stop = false;
  Dag(U c, U t, U s, U l, U color, U depth)
      : nodes(new Vertex[c + 1]), arcs(new Arc[c + 1]),
        tt(new CacheEntry[1u << t]{}), cap(c), bits(t), scale(s), slack(l),
        target(color), limit(depth) {
    nodes[1] = {1, 1, 0, 0};
  }
  U find(const Board &b, U depth, U pn, U dn) {
#ifdef ANTICHESS_MIXED_TT
    // Mix occupancy independently of piece type. Otherwise white pawns
    // cancel between side[0] and pieces[Pawn] before the first multiply.
    auto mix = [](Bits x) {
      x = (x ^ (x >> 30)) * 0xbf58476d1ce4e5b9ULL;
      x = (x ^ (x >> 27)) * 0x94d049bb133111ebULL;
      return x ^ (x >> 31);
    };
    Bits k = mix(b.side[0] + 0x9e3779b97f4a7c15ULL) ^
             mix(b.side[1] + 0x517cc1b727220a95ULL);
#ifdef TRANSFER
    constexpr U layer = 0; // Preserve cross-layer lookup below.
#else
    U layer = depth;
#endif
    k ^= mix(Bits(layer * 256u + U(b.turn) * 128u + U(b.ep + 1)));
    for (int i = 1; i <= 6; ++i)
      k ^= mix(b.pieces[i] + 0xd6e8feb86659fd93ULL * i);
#else
    Bits k = b.side[0] ^ (b.side[1] * 0x9e3779b97f4a7c15ULL) ^ depth;
#ifdef TRANSFER
    k ^= depth;
    k ^= Bits(b.turn) << 7;
#endif
    for (int i = 1; i <= 6; i++)
      k = (k ^ b.pieces[i]) * 0x517cc1b727220a95ULL;
#endif
    auto &e = tt[k >> (64 - bits)];
#ifdef TRANSFER
    // Completed strategies no longer depend on remaining search budget.
    // An exclusion or a defender success is never reusable across layers.
    if (e.id && e.generation != depth &&
        (b.turn == int(target) ? !nodes[e.id].pn : !nodes[e.id].dn) &&
        std::memcmp(&e.board, &b, sizeof b) == 0) {
      ++hits;
      return e.id;
    }
#endif
    if (e.generation == depth && std::memcmp(&e.board, &b, sizeof b) == 0) {
      hits++;
      return e.id;
    }
    e = {b, ++nodesUsed, depth};
    nodes[nodesUsed] = {pn, dn, 0, 0};
    return nodesUsed;
  }
  void visit(U id, const Board &b, Bound phi, Bound delta, U layer, U depth) {
    if (depth >= 256) {
      stop = true;
      return;
    }
    if (++visits > size_t(cap) * 20) {
      stop = true;
      return;
    }
    Vertex &n = nodes[id];
    if (!n.pn || !n.dn)
      return;
#ifdef BAN_CYCLE
    // An exclusion can deprive another path of a useful transposition.
    // It can never supply an attacker win. Replay decides acceptance.
    trail[depth] = b;
    for (int j = int(depth) - 4; j >= 0; j -= 2) {
      if (b.side[0] != trail[j].side[0] || b.side[1] != trail[j].side[1]) {
        if (__builtin_popcountll(b.side[0] | b.side[1]) !=
            __builtin_popcountll(trail[j].side[0] | trail[j].side[1]))
          break;
        continue;
      }
      if (!std::memcmp(&b, &trail[j], sizeof b)) {
        n = U(b.turn) == target ? Vertex{ceilingPN, 0, 0, 0}
                                : Vertex{0, ceilingPN, 0, 0};
        cut++;
        return;
      }
    }
#endif
    if (layer >= limit) {
      // Unavailable to the attacker. This cannot prove a defender win.
      n = U(b.turn) == target ? Vertex{ceilingPN, 0, 0, 0}
                              : Vertex{0, ceilingPN, 0, 0};
      cut++;
      return;
    }
    MoveBuffer<MaxMoves> moves;
    bool ready = false;
    U us = shedCost(b.side[b.turn], scale),
      them = shedCost(b.side[1 - b.turn], scale);
    if (!n.head && !n.pending) {
#ifdef FORTRESS_SEARCH
      // This build has its own non-loss exporter. Never enable this
      // shortcut in ordinary proof search.
      if (fortress(b)) {
        n = b.turn ? Vertex{ceilingPN, 0, 0, 0} : Vertex{0, ceilingPN, 0, 0};
        return;
      }
#endif
      expand(b, tables, moves);
      ready = true;
      expanded++;
      if (moves.count <= 0) {
        n = moves.count < 0 ? Vertex{ceilingPN, 0, 0, 0}
                            : Vertex{0, ceilingPN, 0, 0};
        return;
      }
      if (moves.count > MaxMoves)
        throw std::runtime_error("moves");
      generated += moves.count;
      n.pending = moves.count;
    }
    while (!stop) {
      Bound best = n.pending ? us : ceilingPN,
            second = n.pending > 1 ? us : ceilingPN;
      U choice = 0;
      Bound sum = them * n.pending;
      // Other parents may have changed every live child since the last call.
      for (U a = n.head; a; a = arcs[a].next) {
        auto &v = nodes[arcs[a].dest];
        if (v.dn <= best) {
          second = best;
          best = v.dn;
          choice = a;
        } else
          second = std::min(second, v.dn);
        sum = std::min(ceilingPN, sum + v.pn);
      }
      n.pn = best;
      n.dn = sum;
      if (!best || !sum || best >= phi || sum >= delta)
        return;
      if (!choice) {
        if (used == cap) {
          stop = true;
          return;
        }
        if (!ready) {
          expand(b, tables, moves);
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
      Bound rest = sum - nodes[a.dest].pn;
      visit(a.dest, b.after(a.move), delta - rest,
            std::min(phi, second + 1 + (slack ? second / slack : 0)),
            next(b, a.move, layer), depth + 1);
    }
  }
  std::vector<Node> proof{1};
  void extract(U id, U out, U depth) {
    if (depth >= 256 || proof.size() > 16000000)
      throw DrawRisk{};
    auto &n = nodes[id];
    if ((n.pn && n.dn) || (n.pn && n.pending))
      throw std::runtime_error("open");
    proof[out].proof = n.pn ? anti::infinity : 0;
    proof[out].disproof = n.dn ? anti::infinity : 0;
    U ids[MaxMoves], k = 0;
    for (U a = n.head; a; a = arcs[a].next) {
      auto &v = nodes[arcs[a].dest];
      if (!n.pn && v.dn)
        continue;
      ids[k++] = a;
      if (!n.pn)
        break;
    }
    U base = proof.size();
    proof[out].first = base;
    proof[out].count = k;
    proof.resize(base + k);
    for (U i = 0; i < k; i++) {
      auto &a = arcs[ids[k - i - 1]];
      proof[base + i].move = a.move;
      extract(a.dest, base + i, depth + 1);
    }
  }
};
int main(int argc, char **argv) try {
  if (argc != 6)
    throw std::runtime_error("dag slots cache_bits scale slack out.json < fen");
  U cap = std::stoul(argv[1]), bits = std::stoul(argv[2]),
    scale = std::stoul(argv[3]), slack = std::stoul(argv[4]);
  if (!cap || cap > 2000000000 || bits > 26 || !bits || scale > 32)
    throw std::runtime_error("args");
  std::string fen, s;
  std::getline(std::cin, fen);
  auto p = parse(fen);
  int clock;
  std::istringstream in(fen);
  if (!(in >> s >> s >> s >> s >> clock) || clock < 0)
    throw std::runtime_error("clock");
  U target = p.side, limit = 80;
  if (auto color = getenv("TARGET_COLOR"))
    target = std::string(color) == "white" ? 0 : 1;
  if (auto depth = getenv("BLACK_DEPTH"))
    limit = std::stoul(depth);
  if (!limit || limit > 200)
    throw std::runtime_error("limit");
  auto t = Clock::now();
  Dag d(cap, bits, scale, slack, target, limit);
  d.visit(1, Board(p), ceilingPN, ceilingPN, 0, 0);
  auto end = Clock::now();
  auto &n = d.nodes[1];
  size_t checked = 0;
  std::string result = "unknown";
  std::ostringstream proof;
  if (!d.stop && !(target == U(p.side) ? n.pn : n.dn))
    try {
      d.extract(1, 0, 0);
      Fold{d.proof, {}}.visit(0, p);
      Verifier v{d.proof};
      v.check(0, p, clock, proof);
      checked = v.checked;
      result = n.pn ? "loss" : "win";
    } catch (const DrawRisk &) {
      result = "unknown";
    }
  auto done = Clock::now();
  if (checked) {
    std::ofstream file(argv[5]);
    file << proof.view() << '\n';
    file.close();
    if (!file)
      throw std::runtime_error("write");
  }
  std::cout << std::fixed << std::setprecision(6) << result << "," << checked
            << "," << d.expanded << "," << d.used << "," << d.generated << ","
            << d.hits << "," << std::chrono::duration<double>(end - t).count()
            << "," << std::chrono::duration<double>(done - t).count() << ","
            << n.pn << "," << n.dn << "," << d.cut << "," << d.visits << "\n";
  return 0;
} catch (const std::exception &e) {
  std::cerr << e.what() << "\n";
  return 1;
}
