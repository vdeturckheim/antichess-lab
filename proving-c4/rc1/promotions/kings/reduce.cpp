// Clock-constrained strategy reducer derived from antichess-lab bench/frontier/merge.cpp and bench/hard-search/strategy.hpp.
#define CERT_LIBRARY
#define CERT_WIDE
#define CERT_EXACT_QUIET
#include "../../../../bench/hard-search/check-dag.cpp"
#include <tuple>
std::string mode;
#include <algorithm>
#include <fstream>
#include <iostream>
#include <limits>
#include <queue>
#include <unordered_map>
#include <vector>
using namespace anti;
using Cost = __uint128_t;
constexpr Cost inf = std::numeric_limits<Cost>::max();
using Id = unsigned;
struct Edge {
  Id to;
  Move m;
};
struct State {
  Position pos;
  bool win;
  std::vector<Edge> parents, strategy;
  Cost cost = inf, sum = 1;
  unsigned quiet = 0;
  unsigned need = 0;
  int tag=0;
};
std::vector<State> pool;
std::unordered_map<std::string, Id> indexOf;
std::string key(const Position &p) {
  static_assert(sizeof(Position) == 66);
  return {reinterpret_cast<const char *>(&p), sizeof p};
}
std::string uci(Move m) {
  std::string x{char('a' + m.from % 8), char('1' + m.from / 8),
                char('a' + m.to % 8), char('1' + m.to / 8)};
  if (m.promotion)
    x += " pnbrqk"[m.promotion];
  return x;
}
void require(bool b) {
  if (!b)
    throw std::runtime_error("invalid strategy pool");
}
void minimize(bool partial = false) {
  using Item = std::tuple<unsigned,Cost,Id>;
  std::priority_queue<Item, std::vector<Item>, std::greater<Item>> q;
  for (Id i = 0; i < pool.size(); i++) {
    auto &n = pool[i];
    auto l = legal(n.pos);
    bool enemy = false;
    for (auto pc : n.pos.squares)
      if (pc && color(pc) != n.pos.side)
        enemy = true;
    if (!enemy || !l.count) {
      if (n.win != enemy) {
        require(partial);
        continue;
      }
      n.cost = 1;
      q.emplace(0,1,i);
      continue;
    }
    n.need = l.count;
    for (int j = 0; j < l.count; j++) {
      Move m = l.items[j];
      auto it = indexOf.find(key(play(n.pos, m)));
      if (it == indexOf.end() || pool[it->second].win == n.win) {
        require(n.win || partial);
        continue;
      }
      pool[it->second].parents.push_back({i, m});
    }
  }
  while (!q.empty()) {
    auto [order,cost,id] = q.top();
    q.pop();
    for (auto e : pool[id].parents) {
      auto &n = pool[e.to];
      if (n.cost != inf)
        continue;
      auto quiet = kind(n.pos.squares[e.m.from])==Pawn || n.pos.squares[e.m.to] ? 0u : pool[id].quiet + 1;
      if (quiet >= 100) continue;
      n.quiet=std::max(n.quiet,quiet);
      if(cost >= inf - n.sum)continue;
      if(mode=="height") n.sum = std::max(n.sum,cost+1);else n.sum += cost;
      n.strategy.push_back({id, e.m});
      if (n.win || !--n.need) {
        n.cost = n.sum;
        q.emplace(mode=="quiet" ? n.quiet : 0,n.cost,e.to);
      }
    }
  }
}
// Include after frontier/merge.cpp. A depth-first stream of Black moves.
// First visits use the full position. Defenses are ordered by UCI text.
void writeStrategy(std::ostream &out, Id root = 0) {
  std::vector<bool> seen(pool.size());
  auto send = [&](auto &&self, Id i) -> void {
    if (seen[i])
      return;
    seen[i] = true;
    auto &n = pool[i];
    require(n.cost != inf && n.win == bool(n.pos.side));
    if (n.strategy.empty())
      return;
    if (n.win) {
      require(n.strategy.size() == 1);
      out << uci(n.strategy[0].m) << '\n';
    } else {
      std::sort(n.strategy.begin(), n.strategy.end(),
                [](Edge a, Edge b) { return uci(a.m) < uci(b.m); });
    }
    for (auto e : n.strategy) {
      require(pool[e.to].cost < n.cost);
      self(self, e.to);
    }
  };
  send(send, root);
  if (!out)
    throw std::runtime_error("cannot write strategy");
}
using namespace cert;

int tag;
bool prefixes = false;
void visit(Position p, std::istream& input) {
  auto [it, added] = indexOf.emplace(key(p), pool.size());
  if (added)
    pool.push_back(State{p, bool(p.side)});
  auto &n = pool[it->second];
  if (n.tag == tag)
    return;
  n.tag = tag;
  bool enemy = false;
  for (auto pc : p.squares)
    if (pc && color(pc) != p.side)
      enemy = true;
  auto moves = legal(p);
  if (!enemy || !moves.count)
    return;
  if (p.side) {
    std::string move;
    // A snapshot can stop between any two bytes. Only consume full lines.
    if (!std::getline(input, move) || (prefixes && input.eof())) {
      require(prefixes && input.eof() && !input.bad());
      return;
    }
    for (int i = 0; i < moves.count; ++i)
      if (code(moves.items[i]) == move) {
        visit(play(p, moves.items[i]), input);
        return;
      }
    throw std::runtime_error("illegal choice");
  }
  std::sort(moves.items, moves.items + moves.count,
            [](Move a, Move b) {return code(a) < code(b);});
  for (int i = 0; i < moves.count; ++i)
    visit(play(p, moves.items[i]), input);
}

int main(int argc, char **argv) try {
  require(argc == 3);
  mode = argv[1];
  require(mode == "height" || mode == "quiet" || mode == "size");
  prefixes = std::string(argv[2]) == "--prefix-group";
  if (!prefixes && std::string(argv[2]) != "--group") {
    ++tag;
    visit(parse(argv[2]), std::cin);
    require(std::cin.peek() == EOF);
    minimize();
    writeStrategy(std::cout);
    return 0;
  }
  std::vector<Id> roots;
  std::string line;
  while (std::getline(std::cin, line)) {
    const auto name = std::to_string(++tag);
    require(line.starts_with(name + "\t"));
    auto p = parse(line.substr(name.size() + 1));
    std::ifstream input(name + ".raw");
    require(bool(input));
    visit(p, input);
    require(input.peek() == EOF);
    roots.push_back(indexOf.at(key(p)));
  }
  minimize(prefixes);
  for (unsigned i = 0; i < roots.size(); ++i) {
    auto id = roots[i];
    if (pool[id].cost == inf) {
      std::cerr << "Unresolved root " << i + 1 << '\n';
      continue;
    }
    std::ofstream output(std::to_string(i + 1) + ".reduced");
    writeStrategy(output, id);
  }
} catch (std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
