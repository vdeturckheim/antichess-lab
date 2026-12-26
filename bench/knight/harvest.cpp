// Keep completed White subproofs from an otherwise incomplete DFPN.
// Outputs are candidate streams. The independent verifier decides whether
// a stream can be retained and must check any later composition anew.
#define HARD_SEED
#define HARD_CLOSED
#define HARD_FREEZE
#include "reference.hpp"
#include <filesystem>
#include <tuple>

struct Plan {
  U missing, mass, arc;
  auto operator<=>(const Plan &) const = default;
};
int main(int argc, char **argv) try {
  if (argc != 8)
    throw std::runtime_error("slots bits order discount slack plans prefix");
  std::string fen;
  std::getline(std::cin, fen);
  auto p = parse(fen);
  if (p.side)
    throw std::runtime_error("White to move required");
  U slots = std::stoul(argv[1]), bits = std::stoul(argv[2]);
  U count = std::stoul(argv[6]);
  if (!slots || !bits || bits > 24 || !count)
    throw std::runtime_error("limits");
  Discount d(slots, bits, 6, std::stoul(argv[5]), 0, 100);
  d.k = std::stoul(argv[4]);
  if (!d.k || d.k > 128)
    throw std::runtime_error("discount");
  d.order = std::stoul(argv[3]);
  d.closedBits = bits;
  d.closed.reset(new CacheEntry[1u << bits]{});
  d.memo = true;
  if (auto path = getenv("WHITE_POOL"))
    d.pool.open(path, false);
  setenv("DAG_ONLY","1",1);
  d.search(1, Board(p), infinity, infinity, 0, 0);
  std::cerr << "#search " << d.expanded << ' ' << d.used << ' '
            << d.generated << ' ' << d.visits << '\n';
  std::cerr << "#imports " << d.pool.hits << '\n';
  U serial = 0;
  auto emit = [&](U id, const Position &root, std::string path) {
    std::string file = std::string(argv[7]) + "-" +
                       std::to_string(++serial) + ".dag";
    bool complete = false;
    if (!d.nodes[id].pn) {
      d.proof.assign(1, {});
      d.emitted.clear();
      indexOf.clear();
      pool.clear();
      std::filesystem::remove(file);
      setenv("DAG_OUT", file.c_str(), 1);
      try {
        d.extract(id, 0, 0);
        trim(d.proof, root);
      } catch (const DrawRisk &) {
        // DAG_ONLY deliberately stops before materializing a JSON tree.
        complete = std::filesystem::exists(file);
      }
    }
    std::cout << (complete ? file : "?") << path << '\n';
  };
  if (!d.nodes[1].pn) {
    emit(1, p, "");
    return 0;
  }
  std::vector<Plan> plans;
  for (U a = d.nodes[1].head; a; a = d.arcs[a].next) {
    auto &v = d.nodes[d.arcs[a].dest];
    if (v.dn == infinity || !v.head) continue;
    U missing = v.pending;
    for (U b = v.head; b; b = d.arcs[b].next)
      missing += d.nodes[d.arcs[b].dest].pn != 0;
    plans.push_back({missing, v.dn, a});
  }
  std::sort(plans.begin(), plans.end());
  for (auto plan : plans) {
    auto a = plan.arc;
    auto q = play(p, d.arcs[a].move);
    auto name = " " + uci(d.arcs[a].move);
    std::unordered_map<std::string,U> children;
    for (U b = d.nodes[d.arcs[a].dest].head; b; b = d.arcs[b].next)
      children.emplace(uci(d.arcs[b].move), d.arcs[b].dest);
    auto moves = legal(q);
    for (int j = 0; j < moves.count; j++) {
      auto b = moves.items[j];
      auto path = name + " " + uci(b);
      auto it = children.find(uci(b));
      if (it != children.end())
        emit(it->second, play(q,b), path);
      else
        std::cout << "?" << path << '\n';
    }
    if (!--count) break;
  }
  return 0;
} catch (const std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
