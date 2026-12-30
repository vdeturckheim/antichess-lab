// DFPN with implicit siblings. Deferred children all have one positive
// prior and occupy no slots until they actually receive work.
#include "../../src/fen.hpp"
#include "../../src/proof.hpp"
#ifdef DFPN_WDL
#include "wdl_filter.hpp"
#endif
#ifdef HARD_SEED
#include "seed.hpp"
#endif
#include <algorithm>
#include <fstream>
#include <iomanip>
using namespace anti;
using U = unsigned;
struct Slot {
  U pn, dn, first, next;
  uint16_t move, pending;
  bool excluded() const { return move & 0x8000; }
  bool solved() const { return !pn || !dn; }
  Move get() const {
    return {uint8_t(move & 63), uint8_t((move >> 6) & 63),
            uint8_t((move >> 12) & 7)};
  }
};
static_assert(sizeof(Slot) == 20);
uint16_t pack(Move m) { return m.from | (m.to << 6) | (m.promotion << 12); }
std::string uci(Move m) {
  std::string s{char('a' + m.from % 8), char('1' + m.from / 8),
                char('a' + m.to % 8), char('1' + m.to / 8)};
  if (m.promotion)
    s.push_back(" pnbrqk"[m.promotion]);
  return s;
}
struct Compact {
#ifdef ORDER_ROOT
  const char *hint = std::getenv("ORDER_MOVE");
  void orderRoot(MoveBuffer<MaxMoves> &list, U depth) const {
    if (depth || !hint || !*hint || std::string_view(hint) == "-")
      return;
    for (int i = 0; i < list.count && i < MaxMoves; ++i)
      if (uci(list.moves[i]) == hint) {
        std::rotate(list.moves, list.moves + i, list.moves + i + 1);
        return;
      }
    throw std::runtime_error("illegal root suggestion");
  }
#endif
#ifdef HARD_SEED
  graft::View pool;
#endif
  std::unique_ptr<Slot[]> tree;
  std::unique_ptr<CacheEntry[]> cache;
  U bits, cap, scale, slack, used = 1;
  size_t hits = 0, expanded = 0, generated = 1;
  bool stopped = false;
  U cutoff = 0, target = 1;
  size_t exclusions = 0;
  // An opposing army confined to bishops of one square color cannot
  // capture our bishop on the other color. Stalemate might still win.
  // Apply the depth exclusion flag, never a reusable outcome.
  bool filterBishops = [] {
    const char *v = std::getenv("BISHOP_FILTER");
    return v && std::string_view(v) == "1";
  }();
  bool strandedBishop(const Board &b) const {
    const Bits foe = b.side[target ^ 1];
    if (!foe || (foe & ~b.pieces[Bishop])) return false;
    const Bits own = b.side[target] & b.pieces[Bishop];
    constexpr Bits dark = 0xaa55aa55aa55aa55ULL;
    return (!(foe & dark) && (own & dark)) ||
           (!(foe & ~dark) && (own & ~dark));
  }
  const Board *path[257]{};
  bool repeats(const Board &b, U d) {
    for (int i = int(d) - 4; i >= 0; i -= 2) {
      auto &prior = *path[i];
      if (prior.side[0] == b.side[0] && prior.side[1] == b.side[1] &&
          std::memcmp(prior.pieces, b.pieces, sizeof b.pieces) == 0)
        return true;
      if (__builtin_popcountll(prior.side[0] | prior.side[1]) !=
          __builtin_popcountll(b.side[0] | b.side[1]))
        break;
    }
    return false;
  }
  Compact(U capacity, U keyBits, U weight, U loosen)
      : tree(new Slot[size_t(capacity) + 1]),
        cache(new CacheEntry[1u << keyBits]{}), bits(keyBits), cap(capacity),
        scale(weight), slack(loosen) {
    tree[1] = {1, 1, 0, 0, 0, 0};
  }
  CacheEntry &lookup(const Board &b) {
    Bits k = b.side[0] ^ (b.side[1] * 0x9e3779b97f4a7c15ULL);
    for (int i = 1; i <= 6; i++)
      k = (k ^ b.pieces[i]) * 0x517cc1b727220a95ULL;
    return cache[(k >> (64 - bits)) ^ unsigned(b.turn)];
  }
  void visit(U id, const Board &b, U phi, U delta, U depth) {
    Slot &n = tree[id];
    if (cutoff) {
      // Search for a target-side strategy against every continuation.
      // Treat any depth or cycle cutoff as an inadmissible strategy,
      // never as an actual opponent proof. Tag these edges and their
      // dependent results to exclude them from cache and certificates.
      path[depth] = &b;
      if (depth >= cutoff || (filterBishops && strandedBishop(b)) || repeats(b, depth)
#ifdef DFPN_WDL
          || (!n.first && !n.pending && wdl_filter::skip(b,target))
#endif
      ) {
        n.move |= 0x8000;
        n.pn = U(b.turn) == target ? infinity : 0;
        n.dn = U(b.turn) == target ? 0 : infinity;
        ++exclusions;
        return;
      }
    }
    if (depth >= 256) {
      n.pn = n.dn = infinity;
      return;
    }
    auto &entry = lookup(b);
    if (entry.id && std::memcmp(&entry.board, &b, sizeof b) == 0) {
      auto &v = tree[entry.id];
      n.first = v.first;
      n.pending = v.pending;
      n.pn = v.pn;
      n.dn = v.dn;
      ++hits;
      return;
    }
#ifdef HARD_SEED
    if (pool.head) {
      auto imported = pool.find(b);
      if (imported) {
        n.first = imported;
        n.pending = graft::marker;
        const bool winning = b.turn == (pool.head->magic == graft::tag);
        n.pn = winning ? 0 : infinity;
        n.dn = winning ? infinity : 0;
        return;
      }
    }
#endif
    MoveBuffer<MaxMoves> list;
    bool ready = false;
    U us = shedCost(b.side[b.turn], scale),
      them = shedCost(b.side[1 - b.turn], scale);
    if (!n.first && !n.pending) {
      expand(b, tables, list);
#ifdef ORDER_ROOT
      orderRoot(list, depth);
#endif
      ready = true;
      ++expanded;
      if (list.count <= 0) {
        n.pn = list.count < 0 ? infinity : 0;
        n.dn = list.count < 0 ? 0 : infinity;
        return;
      }
      if (list.count > MaxMoves) {
        stopped = true;
        return;
      }
      generated += list.count;
      n.pending = list.count;
      n.pn = us;
      n.dn = them * n.pending;
    }
    while (!stopped && !n.solved() && n.pn < phi && n.dn < delta) {
      U best = n.pending ? us : infinity,
        second = n.pending > 1 ? us : infinity, choice = 0;
      // Newest child is first. Prefer the oldest child for ties, as
      // in the left-to-right dense implementation.
      for (U j = n.first; j; j = tree[j].next) {
        U score = tree[j].dn;
        if (score <= best) {
          second = best;
          best = score;
          choice = j;
        } else
          second = smaller(second, score);
      }
      if (!choice) {
        if (used == cap) {
          stopped = true;
          return;
        }
        if (!ready) {
          expand(b, tables, list);
#ifdef ORDER_ROOT
          orderRoot(list, depth);
#endif
          ready = true;
        }
        if (!n.pending || n.pending > list.count)
          throw std::logic_error("invalid reservation");
        Move m = list.moves[list.count - n.pending];
        choice = ++used;
        tree[choice] = {them, us, 0, n.first, pack(m), 0};
        n.first = choice;
        --n.pending;
      }
      auto &v = tree[choice];
      U rest = n.dn - v.pn;
      U next = smaller(phi, second + 1 + (slack ? second / slack : 0));
      visit(choice, b.after(v.get()), delta - rest, next, depth + 1);
      n.pn = smaller(second, v.dn);
      n.dn = smaller(infinity, rest + v.pn);
    }
    if (n.pn == infinity && !n.solved())
      n.dn = infinity;
    if (n.solved()) {
      if (cutoff)
        for (U j = n.first; j; j = tree[j].next) {
          if (!n.pn && tree[j].dn)
            continue;
          if (tree[j].excluded()) {
            n.move |= 0x8000;
            break;
          }
          if (!n.pn)
            break;
        }
      if (!n.excluded())
        entry = {b, id, 1};
    }
  }
  std::vector<Node> proof{1};
#ifdef HARD_SEED
  void importProof(U source, U dest, U depth, bool win, Move incoming) {
    if (depth > 512 || proof.size() > 32000000)
      throw DrawRisk{};
    if (source >= pool.head->count)
      throw std::runtime_error("invalid strategy index");
    auto &n = pool.nodes[source];
    if (n.count > MaxMoves || n.first > pool.head->count ||
        n.count > pool.head->count - n.first)
      throw std::runtime_error("invalid strategy range");
    auto first = U(proof.size());
    proof[dest] = Node{.first = first,
                       .proof = win ? 0 : infinity,
                       .disproof = win ? infinity : 0,
                       .move = incoming,
                       .count = n.count};
    proof.resize(first + n.count);
    for (U j = 0; j < n.count; j++) {
      Slot tmp{};
      tmp.move = pool.nodes[n.first + j].move;
      importProof(n.first + j, first + j, depth + 1, !win, tmp.get());
    }
  }
#endif
  void extract(U id, U dest, U depth = 0) {
    if (depth > 512 || proof.size() > 32000000)
      throw DrawRisk{};
    const auto &n = tree[id];
    if (!n.solved() || n.excluded())
      throw std::logic_error("open proof edge");
#ifdef HARD_SEED
    if (n.pending == graft::marker) {
      importProof(n.first, dest, depth, !n.pn, n.get());
      return;
    }
#endif
    U first = proof.size();
    auto &out = proof[dest];
    out.move = n.get();
    out.proof = n.pn;
    out.disproof = n.dn;
    out.first = first;
    U ids[MaxMoves], size = 0;
    for (U j = n.first; j; j = tree[j].next) {
      if (!n.pn && tree[j].dn)
        continue;
      if (size == MaxMoves)
        throw std::logic_error("too many moves");
      ids[size++] = j;
      if (!n.pn)
        break;
    }
    out.count = size;
    proof.resize(first + size);
    for (U k = 0; k < size; k++)
      extract(ids[size - 1 - k], first + k, depth + 1);
  }
};
#include "repack.hpp"
#ifdef HARD_SHORTCUT
#include "shortcut.hpp"
#endif
int main(int argc, char **argv) try {
  if (argc < 6)
    throw std::runtime_error("usage: compact slots cache_bits scale slack "
                             "output.json [uci...] < fen");
  U cap = std::stoul(argv[1]), bits = std::stoul(argv[2]),
    scale = std::stoul(argv[3]), slack = std::stoul(argv[4]);
  if (!cap || cap > 4200000000u || bits < 1 || bits > 26 || scale > 32)
    throw std::runtime_error("invalid options");
  std::string fen, word;
  std::getline(std::cin, fen);
  Position p = parse(fen);
  int clock;
  std::istringstream in(fen);
  if (!(in >> word >> word >> word >> word >> clock) || clock < 0)
    throw std::runtime_error("missing clock");
  for (int k = 6; k < argc; k++) {
    auto moves = legal(p);
    int j = 0;
    while (j < moves.count && uci(moves.items[j]) != argv[k])
      ++j;
    if (j == moves.count)
      throw std::runtime_error("bad prefix");
    auto m = moves.items[j];
    clock = kind(p.squares[m.from]) == Pawn || p.squares[m.to] ? 0 : clock + 1;
    p = play(p, m);
  }
  using Clock = std::chrono::steady_clock;
  auto t = Clock::now();
  Compact c(cap, bits, scale, slack);
  if (auto *side = std::getenv("TARGET_COLOR")) {
    if (std::string_view(side) == "white")
      c.target = 0;
    else if (std::string_view(side) != "black")
      throw std::runtime_error("TARGET_COLOR must be white or black");
  }
  if (auto *limit = std::getenv("BLACK_DEPTH")) {
    c.cutoff = std::stoul(limit);
    if (c.cutoff > 256)
      throw std::runtime_error("depth > 256");
  }
#ifdef HARD_SEED
  if (auto *path = std::getenv("POOL")) {
    if (c.target != 1)
      throw std::runtime_error("only Black strategy pools supported");
    c.pool.open(path);
  }
#endif
  c.visit(1, Board(p), infinity, infinity, 0);
  if (auto *rounds = std::getenv("REPACK")) {
    if (!c.cutoff)
      throw std::runtime_error("REPACK requires BLACK_DEPTH");
    auto count = std::stoul(rounds);
    while (c.stopped && c.used == cap && count) {
      --count;
      Repack{c, unsigned(p.side), {}}.collect();
      if (c.used >= cap - cap / 20)
        break;
      c.stopped = false;
      c.visit(1, Board(p), infinity, infinity, 0);
    }
  }
  auto end = Clock::now();
  const auto &n = c.tree[1];
  std::string result = "unknown";
  size_t verified = 0;
  std::ostringstream cert;
  if (n.solved() && !n.excluded())
    try {
      c.extract(1, 0);
#ifdef HARD_SHORTCUT
      Shortcut repair{c.proof, {}};
      repair.walk(0, p);
      std::cerr << "#shortcuts " << repair.removed << "\n";
#endif
      Verifier v{c.proof};
      v.check(0, p, clock, cert);
      verified = v.checked;
      result = n.pn ? "loss" : "win";
    } catch (const DrawRisk &) {
      result = "rejected";
    }
  auto done = Clock::now();
  if (verified) {
    std::ofstream file(argv[5]);
    file << cert.view() << '\n';
    file.close();
    if (!file)
      throw std::runtime_error("write proof failed");
  }
  std::cout << std::fixed << std::setprecision(6) << result << "," << verified
            << "," << c.expanded << "," << c.used << "," << c.generated << ","
            << c.hits << "," << std::chrono::duration<double>(end - t).count()
            << "," << std::chrono::duration<double>(done - t).count() << ","
            << n.pn << "," << n.dn << "," << c.exclusions << '\n';
#ifdef HARD_SEED
  std::cerr << "#imports " << c.pool.hits << "\n";
  if (n.pending == graft::marker)
    return 0;
#endif
  for (U j = n.first; j; j = c.tree[j].next) {
    auto &ch = c.tree[j];
    std::cerr << uci(ch.get()) << " " << ch.pn << " " << ch.dn << '\n';
  }
  return 0;
} catch (const std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
