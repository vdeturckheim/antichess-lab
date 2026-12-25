// Rank repeated attacking vertices by their expanded contribution, then
// pool independently replayed alternatives discovered at those positions.
#define MERGE_LIBRARY
#include "../frontier/merge.cpp"
#include <numeric>
#include <sstream>
void read(const Position &p, const std::string &name) {
  std::ifstream f(name);
  std::string json;
  require(bool(std::getline(f, json)) && f.peek() == EOF);
  Reader r{json};
  r.visit(p);
  require(r.s.empty());
}
struct Rank {
  Cost count = 0, weight = 0;
  Id parent = 0;
  Move move{};
};
void rankWork(size_t limit) {
  minimize();
  std::vector<Id> order(pool.size());
  std::iota(order.begin(), order.end(), 0);
  std::sort(order.begin(), order.end(), [](Id a, Id b) {
    return pool[a].cost != pool[b].cost ? pool[a].cost > pool[b].cost : a < b;
  });
  std::vector<Rank> rank(pool.size());
  rank[0].count = 1;
  Cost sum = 0;
  std::vector<Id> choices;
  for (Id i : order) {
    auto &n = pool[i];
    auto &r = rank[i];
    if (!r.count)
      continue;
    require(n.cost != inf);
    sum += r.count;
    if (n.win && r.count > 1 && n.cost >= 80 && n.cost <= 40000 &&
        legal(n.pos).count > 1) {
      require(r.count <= pool[0].cost / n.cost);
      r.weight = n.cost * r.count;
      choices.push_back(i);
    }
    for (auto e : n.strategy) {
      require(pool[e.to].cost < n.cost);
      auto &d = rank[e.to];
      if (!d.count) {
        d.parent = i;
        d.move = e.m;
      }
      d.count += r.count;
    }
  }
  require(sum == pool[0].cost);
  std::sort(choices.begin(), choices.end(), [&](Id a, Id b) {
    return rank[a].weight != rank[b].weight ? rank[a].weight > rank[b].weight
                                            : a < b;
  });
  std::cerr << pool.size() << ',' << sum << ',' << choices.size() << '\n';
  choices.resize(std::min(limit, choices.size()));
  for (Id i : choices) {
    std::vector<Move> path;
    for (Id j = i; j; j = rank[j].parent)
      path.push_back(rank[j].move);
    std::cout << rank[i].weight << ' ' << rank[i].count << ' ' << pool[i].cost;
    for (auto it = path.rbegin(); it != path.rend(); ++it)
      std::cout << ' ' << uci(*it);
    std::cout << '\n';
  }
}
int main(int argc, char **argv) try {
  if (argc != 4)
    throw std::runtime_error("leverage (count|apply) FEN input.json");
  auto root = parse(argv[2]);
  read(root, argv[3]);
  if (std::string_view(argv[1]) != "apply") {
    rankWork(std::stoull(argv[1]));
    return 0;
  }
  std::string line;
  size_t added = 0;
  while (std::getline(std::cin, line)) {
    std::istringstream in(line);
    std::string file, key;
    require(bool(in >> file));
    auto p = root;
    while (in >> key) {
      auto list = legal(p);
      int j = 0;
      while (j < list.count && uci(list.items[j]) != key)
        ++j;
      require(j < list.count);
      p = play(p, list.items[j]);
    }
    require(indexOf.contains(::key(p)));
    read(p, file);
    ++added;
  }
  minimize();
  emit(0);
  std::cout << '\n';
  std::cerr << added << ',' << pool.size() << ',' << pool[0].cost << '\n';
} catch (const std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
