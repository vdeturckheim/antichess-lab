// Pool finite strategies for a common FEN. Compute a smallest expanded
// strategy inside the induced graph. Replay separately before accepting it.
#include "../../src/fen.hpp"
#include <algorithm>
#include <fstream>
#include <iostream>
#include <limits>
#include <queue>
#include <unordered_map>
#include <vector>
using namespace anti;
using Cost = uint64_t;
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
  unsigned need = 0;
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
struct Reader {
  std::string_view s;
  bool take(std::string_view t) {
    if (!s.starts_with(t))
      return false;
    s.remove_prefix(t.size());
    return true;
  }
  Id visit(Position p, unsigned depth = 0) {
    require(depth <= 512 && take(R"({"outcome":")"));
    bool win = take("win");
    require(win || take("loss"));
    require(take(R"(","children":[)"));
    auto [it, added] = indexOf.try_emplace(key(p), pool.size());
    Id id = it->second;
    if (added)
      pool.push_back(State{p, win});
    else
      require(pool[id].win == win);
    auto l = legal(p);
    bool other = false;
    for (auto pc : p.squares)
      if (pc && color(pc) != p.side)
        other = true;
    int edges = !other || !l.count ? 0 : win ? 1 : l.count;
    if (!edges)
      require(win == other);
    for (int j = 0; j < edges; j++) {
      if (j)
        require(take(","));
      require(take(R"({"move":")"));
      auto name = s.substr(0, s.find('"'));
      int k = 0;
      while (k < l.count && uci(l.items[k]) != name)
        ++k;
      require(k < l.count);
      auto m = l.items[k];
      l.items[k] = l.items[--l.count];
      require(take(name) && take(R"(","proof":)"));
      Id next = visit(play(p, m), depth + 1);
      require(pool[next].win != win && take("}"));
    }
    require(take("]}"));
    return id;
  }
};
void minimize(bool partial = false) {
  using Item = std::pair<Cost, Id>;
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
      q.emplace(1, i);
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
    auto [cost, id] = q.top();
    q.pop();
    for (auto e : pool[id].parents) {
      auto &n = pool[e.to];
      if (n.cost != inf)
        continue;
      require(cost < inf - n.sum);
      n.sum += cost;
      n.strategy.push_back({id, e.m});
      if (n.win || !--n.need) {
        n.cost = n.sum;
        q.emplace(n.cost, e.to);
      }
    }
  }
}
void emit(Id i, unsigned depth = 0) {
  auto &n = pool[i];
  require(depth <= 512 && n.cost != inf);
  std::cout << R"({"outcome":")" << (n.win ? "win" : "loss")
            << R"(","children":[)";
  bool first = true;
  for (auto e : n.strategy) {
    if (!first)
      std::cout << ',';
    first = false;
    std::cout << R"({"move":")" << uci(e.m) << R"(","proof":)";
    require(pool[e.to].cost < n.cost);
    emit(e.to, depth + 1);
    std::cout << '}';
  }
  std::cout << "]}";
}
#ifndef MERGE_LIBRARY
int main(int argc, char **argv) try {
  require(argc >= 3);
  for (int i = 2; i < argc; i++) {
    std::ifstream file(argv[i]);
    std::string json;
    require(bool(std::getline(file, json)) && file.peek() == EOF);
    Reader r{json};
    require(r.visit(parse(argv[1])) == 0 && r.s.empty());
  }
  minimize();
  emit(0);
  std::cout << '\n';
  std::cerr << pool.size() << ',' << pool[0].cost << '\n';
} catch (std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
#endif
