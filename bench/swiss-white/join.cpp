// Combine White strategy fragments within one stem. Unprovided replies stay
// unknown. Cost ranks must strictly decrease in the emitted strategy.
// The array-board replay is mandatory after joining, to check clock/history.
#define MERGE_LIBRARY
#include "../frontier/merge.cpp"
#define CERT_LIBRARY
#include "check-white.cpp"
#include "strategy.hpp"

void addWhite(Position p) {
  auto [it, added] = indexOf.try_emplace(key(p), pool.size());
  if (added)
    pool.push_back(State{p, p.side == 0});
  else
    require(pool[it->second].win == (p.side == 0));
}

int main(int argc, char **argv) try {
  require(argc == 2);
  auto root = parse(argv[1]);
  addWhite(root);
  std::string line;
  while (std::getline(std::cin, line)) {
    std::istringstream row(line);
    std::string file, name;
    require(bool(row >> file));
    Position pos = root;
    while (row >> name) {
      auto moves = legal(pos);
      int i = 0;
      while (i < moves.count && uci(moves.items[i]) != name)
        ++i;
      require(i < moves.count);
      pos = play(pos, moves.items[i]);
      addWhite(pos);
    }
    std::ifstream in(file);
    if (file.ends_with(".dag")) {
      require(bool(in));
      cert::Replay verifier{in};
      verifier.verify(pos, 0); // Final replay checks actual root clock.
      for (const auto &item : verifier.states) {
        Position q;
        std::memcpy(&q, item.first.data(), sizeof q);
        addWhite(q);
      }
      continue;
    }
    std::string json;
    require(bool(std::getline(in, json)) && in.peek() == EOF);
    Reader r{json};
    r.visit(pos);
    require(r.s.empty());
  }
  minimize(true);
  if (pool[0].cost == inf) {
    std::cerr << "unresolved root, need " << pool[0].need << " more replies\n";
    return 2;
  }
  writeStrategy(std::cout);
} catch (const std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
