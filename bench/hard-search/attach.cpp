// Close unresolved Black work items by reaching existing strategy states.
// A known state always came from a complete input or completed child proof.
// The board key ignores history, so replay each export from its true prefix.
#define MERGE_LIBRARY
#include "../frontier/merge.cpp"
#include <sstream>
struct Gap {
  Position p;
  std::string path;
};
struct Reconnect {
  std::unordered_map<std::string, unsigned> failed;
  size_t cap, visits = 0;
  bool tryWin(const Position &p, unsigned depth) {
    if (visits >= cap)
      return false;
    ++visits;
    auto k = key(p);
    if (indexOf.contains(k))
      return true;
    if (!depth)
      return false;
    if (auto it = failed.find(k); it != failed.end() && it->second >= depth)
      return false;
    bool other = false;
    for (auto pc : p.squares)
      if (pc && color(pc) != p.side) {
        other = true;
        break;
      }
    auto l = legal(p);
    bool solved = false;
    if (!other || !l.count)
      solved = (p.side == other);
    else {
      solved = !p.side;
      // Preserve time for late successful attacking choices. At each
      // attacking node test immediate rejoins before the recursive pass.
      if (p.side && depth > 1) {
        for (int j = 0; j < l.count; j++)
          if (tryWin(play(p, l.items[j]), 0)) {
            solved = true;
            break;
          }
      }
      if (!p.side || !solved)
        for (int j = 0; j < l.count && visits < cap; j++) {
          if (tryWin(play(p, l.items[j]), depth - 1) == bool(p.side)) {
            solved = bool(p.side);
            break;
          }
        }
    }
    if (visits >= cap)
      return false;
    if (solved) {
      if (indexOf.try_emplace(k, pool.size()).second)
        pool.push_back(State{p, bool(p.side)});
    } else
      failed[k] = depth;
    return solved;
  }
};
int main(int argc, char **argv) try {
  if (argc != 5)
    throw std::runtime_error("attach fen folder depth calls");
  auto start = parse(argv[1]);
  unsigned maxDepth = std::stoul(argv[3]);
  size_t cap = std::stoull(argv[4]);
  require(maxDepth > 0 && maxDepth <= 18 && cap > 100);
  std::string line;
  std::vector<Gap> gaps;
  std::unordered_map<std::string, std::string> seen;
  while (std::getline(std::cin, line)) {
    std::istringstream in(line);
    std::string name, word, path;
    require(bool(in >> name));
    auto p = start;
    while (in >> word) {
      path += " " + word;
      auto l = legal(p);
      int j = 0;
      while (j < l.count && uci(l.items[j]) != word)
        ++j;
      require(j < l.count);
      p = play(p, l.items[j]);
    }
    require(p.side == 1);
    if (name == "?") {
      gaps.push_back({p, path});
      continue;
    }
    auto [it, added] = seen.try_emplace(name, key(p));
    if (!added) {
      require(it->second == key(p));
      continue;
    }
    std::ifstream file(name);
    std::string json;
    require(bool(std::getline(file, json)) && file.peek() == EOF);
    Reader r{json};
    auto id = r.visit(p);
    require(r.s.empty() && pool[id].win);
  }
  std::cerr << "initial," << pool.size() << ',' << gaps.size() << '\n';
  std::vector<size_t> calls;
  for (auto &g : gaps) {
    Reconnect search{{}, cap};
    for (unsigned n = 1; n <= maxDepth && search.visits < cap; n++)
      if (search.tryWin(g.p, n))
        break;
    calls.push_back(search.visits);
  }
  minimize();
  std::cerr << "final," << pool.size() << '\n';
  for (size_t i = 0; i < gaps.size(); i++) {
    auto &g = gaps[i];
    auto found = indexOf.find(key(g.p));
    Cost cost = 0;
    if (found != indexOf.end()) {
      auto id = found->second;
      cost = pool[id].cost;
      require(cost != inf);
      std::ofstream out(std::string(argv[2]) + "/" + std::to_string(i + 1) +
                        ".json");
      auto old = std::cout.rdbuf(out.rdbuf());
      emit(id);
      std::cout << '\n';
      std::cout.rdbuf(old);
      out.close();
      require(bool(out));
    }
    std::cout << i + 1 << ',' << calls[i] << ',' << cost << ','
              << g.path.substr(1) << '\n';
  }
} catch (const std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
