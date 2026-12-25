// Build the prefix graph implied by many partial solutions. Uncovered
// defenses remain unresolved. Missing attacker moves may be ignored.
// Input lines are UCI key, FEN, path to JSON or "-" (tabs).
#define MERGE_LIBRARY
#include "merge.cpp"
int main(int argc, char **argv) try {
  if (argc != 4)
    throw std::runtime_error("join key fen w|b");
  std::string root = argv[1];
  auto start = parse(argv[2]);
  int target = std::string(argv[3]) == "b";
  auto add = [&](const Position &p) {
    bool win = p.side == target;
    auto [it, fresh] = indexOf.try_emplace(key(p), pool.size());
    if (fresh)
      pool.push_back(State{p, win});
    else
      require(pool[it->second].win == win);
  };
  add(start);
  std::string name, fen, file;
  size_t used = 0;
  while (std::getline(std::cin, name, '\t') &&
         std::getline(std::cin, fen, '\t') && std::getline(std::cin, file)) {
    if (!name.starts_with(root))
      continue;
    auto end = parse(fen);
    std::string json;
    if (file != "-") {
      std::ifstream in(file);
      require(bool(std::getline(in, json)) && in.peek() == EOF);
      if (json.starts_with(R"({"outcome":"win")") != (end.side == target))
        continue;
    }
    auto p = start;
    size_t offset = root.size();
    while (offset < name.size()) {
      auto moves = legal(p);
      bool found = false;
      for (int j = 0; j < moves.count; j++) {
        auto m = moves.items[j];
        auto word = uci(m);
        if (name.compare(offset, word.size(), word))
          continue;
        p = play(p, m);
        add(p);
        found = true;
        offset += word.size();
        break;
      }
      require(found);
    }
    require(key(p) == key(end));
    if (file == "-")
      continue;
    Reader r{json};
    r.visit(end);
    require(r.s.empty());
    used++;
  }
  minimize(true);
  std::cerr << "inputs=" << used << " positions=" << pool.size() << " ";
  if (pool[0].cost == inf) {
    std::cerr << "unknown\n";
    return 2;
  }
  std::cerr << "tree=" << pool[0].cost << "\n";
  emit(0);
  std::cout << '\n';
} catch (const std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
