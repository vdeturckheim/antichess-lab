// Pool strategies for one side under multiple opening prefixes. Unknown roots
// cannot contribute a solved edge. A second, heuristic pass selects where
// to spend another round of two-ply expansions.
#define MERGE_LIBRARY
#include "merge.cpp"
#define main unused_expand_main
#include "expand.cpp"
#undef main
#include <set>
std::unordered_map<Id, std::pair<std::string, std::string>> paths;
int targetSide = 1;
Id remember(Position p) {
  auto [it, fresh] = indexOf.try_emplace(key(p), pool.size());
  if (fresh)
    pool.push_back(State{p, (p.side == targetSide)});
  else
    require(pool[it->second].win == (p.side == targetSide));
  return it->second;
}
Id walk(std::string_view path, const std::string &text) {
  Position p = parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1");
  std::string prefix;
  int clock = 0, number = 1;
  auto id = remember(p);
  while (!path.empty()) {
    auto moves = legal(p);
    int j = 0;
    while (j < moves.count && !path.starts_with(uci(moves.items[j])))
      ++j;
    require(j < moves.count);
    auto m = moves.items[j];
    clock = kind(p.squares[m.from]) == Pawn || p.squares[m.to] ? 0 : clock + 1;
    number += p.side;
    path.remove_prefix(uci(m).size());
    prefix += uci(m);
    p = play(p, m);
    id = remember(p);
    paths.try_emplace(id, prefix, fen(p, clock, number));
  }
  require(key(p) == key(parse(text)));
  return id;
}
using Plan = std::pair<Cost, std::vector<Id>>;
std::unordered_map<Id, Plan> estimate;
std::set<Id> active;
// Heuristic only. Restrict the plan to moves with a full reply census.
Plan suggest(Id i, int depth) {
  if (pool[i].cost != inf)
    return {0, {}};
  if (depth > 40 || active.contains(i))
    return {inf, {}};
  if (auto it = estimate.find(i); it != estimate.end())
    return it->second;
  active.insert(i);
  auto &n = pool[i];
  auto l = legal(n.pos);
  Plan plan{n.win ? inf : 1, {}};
  bool expanded = false;
  for (int j = 0; j < l.count; ++j) {
    auto it = indexOf.find(key(play(n.pos, l.items[j])));
    if (it == indexOf.end() ||
        (!paths.contains(it->second) && pool[it->second].cost == inf)) {
      if (n.win)
        continue;
      plan = {inf, {}};
      break;
    }
    auto [cost, children] = suggest(it->second, depth + 1);
    if (n.win) {
      expanded = true;
      if (cost < plan.first)
        plan = {cost + 1, std::move(children)};
    } else {
      if (cost == inf || cost >= inf - plan.first) {
        plan = {inf, {}};
        break;
      }
      plan.first += cost;
      plan.second.insert(plan.second.end(), children.begin(), children.end());
    }
  }
  if (n.win && !expanded && l.count)
    plan = {100, {i}};
  active.erase(i);
  if (plan.first != inf)
    estimate.emplace(i, plan);
  return plan;
}
int main(int argc, char **argv) try {
  require(argc == 3);
  std::string k, text, file;
  std::vector<Id> roots;
  std::ifstream input(argv[1]);
  while (std::getline(input, k, '\t') && std::getline(input, text)) {
    if (roots.empty()) targetSide = parse(text).side;
    require(parse(text).side == targetSide);
    roots.push_back(walk(k, text));
  }
  require(!roots.empty());
  std::set<std::string> read;
  while (std::getline(std::cin, k, '\t') &&
         std::getline(std::cin, text, '\t') && std::getline(std::cin, file)) {
    auto id = walk(k, text);
    if (file == "-" || !read.insert(file).second)
      continue;
    std::ifstream f(file);
    std::string json;
    require(bool(std::getline(f, json)) && f.peek() == EOF);
    Reader r{json};
    require(r.visit(parse(text)) == id && r.s.empty());
  }
  minimize(true);
  std::cerr << read.size() << " inputs " << pool.size() << " boards\n";
  std::set<Id> scheduled;
  int number = 0;
  for (auto id : roots) {
    ++number;
    if (pool[id].cost != inf) {
      std::cerr << number << " tree " << pool[id].cost << "\n";
      if (pool[id].cost <= 10000000) {
        std::ofstream out(std::string(argv[2]) + std::to_string(number) +
                          ".json");
        auto save = std::cout.rdbuf(out.rdbuf());
        emit(id);
        std::cout << std::endl;
        std::cout.rdbuf(save);
        require(bool(out));
      }
    } else {
      estimate.clear();
      auto pending = suggest(id, 0);
      std::cerr << number << " open " << pending.second.size() << "\n";
      for (auto i : pending.second)
        if (scheduled.insert(i).second) {
          auto &[name, fen] = paths.at(i);
          std::cout << name << '\t' << fen << '\n';
        }
    }
  }
} catch (std::exception &e) {
  std::cerr << e.what() << "\n";
  return 1;
}
