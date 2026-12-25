// Reroute Black choices within a checked DAG, optimizing for the number
// of *distinct* choices. Always check each output in a separate process.
#define CERT_LIBRARY
#include "check-dag.cpp"
using namespace cert;
using Id = uint32_t;
struct Edge {
  Id to;
  Move move;
};
struct Node {
  Position p{};
  Stats result{};
  Id first = 0, count = 0, refs = 0, potential = 0;
  bool sent = false;
};
struct Graph {
  std::vector<Node> nodes;
  std::vector<Edge> edges;
  std::vector<std::vector<Id>> levels;
  std::unordered_map<std::string, Id> ids;
  Id root;
  Graph(Replay &proof, Position start) {
    nodes.reserve(proof.states.size());
    ids.reserve(proof.states.size());
    for (auto &[key, state] : proof.states) {
      Position p;
      std::memcpy(&p, key.data(), sizeof p);
      ids.emplace(key, nodes.size());
      nodes.push_back(Node{p, state});
    }
    proof.states.clear();
    root = ids.at(identity(start));
    nodes[root].refs = 1;
    levels.resize(nodes[root].result.height + 1);
    for (Id i = 0; i < nodes.size(); ++i) {
      auto &src = nodes[i];
      auto p = src.p;
      auto &r = src.result;
      levels.at(r.height).push_back(i);
      if (!r.height)
        continue;
      auto moves = legal(p);
      src.first = edges.size();
      if (!p.side)
        std::sort(moves.items, moves.items + moves.count,
                  [](Move x, Move y) { return code(x) < code(y); });
      for (int j = 0; j < moves.count; ++j) {
        auto m = moves.items[j];
        bool selected = !p.side || code(m) == code(r.choice);
        auto it = ids.find(identity(play(p, m)));
        if (it == ids.end()) {
          check(!selected, "missing");
          continue;
        }
        auto &child = nodes[it->second];
        if (child.result.height >= r.height ||
            (!zero(p, m) && 1 + child.result.quiet > r.quiet)) {
          check(!selected, "inadmissible");
          continue;
        }
        edges.push_back({it->second, m});
        ++src.count;
        ++child.potential;
        if (selected) {
          ++child.refs;
          if (p.side)
            std::swap(edges.back(), edges[src.first]);
        }
      }
      check(src.count &&
                (!p.side || code(edges[src.first].move) == code(r.choice)),
            "edge");
    }
    // Stable order for equal-height nodes on every platform.
    for (auto &layer : levels)
      std::sort(layer.begin(), layer.end(), [&](Id x, Id y) {
        return std::memcmp(&nodes[x].p, &nodes[y].p, sizeof(Position)) < 0;
      });
  }
  Id degree(const Node &v) const { return v.p.side && v.count ? 1 : v.count; }
  void drop(Id i) {
    auto &v = nodes[i];
    check(v.refs, "underflow");
    if (--v.refs)
      return;
    for (Id j = 0; j < degree(v); ++j)
      drop(edges[v.first + j].to);
  }
  void shrink(int mode) {
    size_t swaps = 0;
    for (auto itr = levels.rbegin(); itr != levels.rend(); ++itr)
      for (Id i : *itr) {
        auto &v = nodes[i];
        if (!v.refs || !v.p.side || v.count < 2)
          continue;
        auto &first = edges[v.first];
        auto &old = nodes[first.to];
        auto score = [&](const Node &n) {
          // Subtract this parent's own link to isolate independent reuse.
          uint64_t refs = n.refs - ((mode >= 3 && &n == &old) ? 1 : 0);
          return refs * (mode >= 2 ? 16 : 1) + (mode >= 2 ? n.potential : 0);
        };
        Id pick = 0;
        for (Id j = 1; j < v.count; ++j) {
          auto &cand = nodes[edges[v.first + j].to];
          if (!cand.refs) {
            if (mode != 4)
              continue;
            // We may restore a discarded White defense if every
            // successor is still reachable from the current graph.
            bool ok = true;
            for (Id h = 0; h < degree(cand); ++h)
              if (!nodes[edges[cand.first + h].to].refs) {
                ok = false;
                break;
              }
            if (!ok)
              continue;
          }
          if (mode == 5 && cand.result.size > old.result.size)
            continue;
          if (mode == 0 && cand.result.size > old.result.size)
            continue;
          auto &best = nodes[edges[v.first + pick].to];
          if (score(cand) > score(best) ||
              (score(cand) == score(best) &&
               cand.result.size < best.result.size))
            pick = j;
        }
        if (pick) {
          auto &dest = nodes[edges[v.first + pick].to];
          if (!dest.refs++) {
            for (Id h = 0; h < degree(dest); ++h)
              ++nodes[edges[dest.first + h].to].refs;
          }
          drop(first.to);
          std::swap(first, edges[v.first + pick]);
          ++swaps;
        }
      }
    std::cerr << "swaps," << swaps << "\n";
  }
  void out(Id i) {
    auto &v = nodes[i];
    check(v.refs, "dead");
    if (v.sent)
      return;
    v.sent = true;
    if (v.p.side && v.count)
      std::cout << code(edges[v.first].move) << '\n';
    for (Id j = 0; j < degree(v); ++j)
      out(edges[v.first + j].to);
  }
};
int main(int argc, char **argv) try {
  check(argc == 4, "prune FEN file mode");
  auto p = parse(argv[1]);
  std::istringstream row(argv[1]);
  std::string s;
  int quiet;
  check(bool(row >> s >> s >> s >> s >> quiet), "fen");
  std::ifstream f(argv[2]);
  Replay replay{f};
  replay.verify(p, quiet);
  Graph g(replay, p);
  int mode = std::stoi(argv[3]);
  check(mode >= 0 && mode <= 5, "mode");
  g.shrink(mode);
  g.out(g.root);
  check(bool(std::cout), "write");
} catch (const std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
