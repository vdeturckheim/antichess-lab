// Combine previously checked JSON and compact streams, re-evaluate all
// Black choices in the resulting state pool, then write the winning stream.
// Always replay the output against its FEN in a separate process.
#define MERGE_LIBRARY
#include "../frontier/merge.cpp"
#include "strategy.hpp"
#define CERT_LIBRARY
#include "check-dag.cpp"
void add(Position p) {
  auto [it, fresh] = indexOf.try_emplace(key(p), pool.size());
  if (fresh)
    pool.push_back(State{p, bool(p.side)});
  else
    require(pool[it->second].win == bool(p.side));
}
int main(int argc, char **argv) try {
  require(argc == 2);
  auto root = parse(argv[1]);
  std::istringstream fen(argv[1]);
  std::string s;
  int clock;
  require(bool(fen >> s >> s >> s >> s >> clock) && clock >= 0);
  add(root);
  size_t files = 0;
  std::string line;
  while (std::getline(std::cin, line)) {
    std::istringstream row(line);
    std::string file;
    require(bool(row >> file) && file != "?");
    Position p = root;
    int quiet = clock;
    while (row >> s) {
      auto moves = legal(p);
      int j = 0;
      while (j < moves.count && uci(moves.items[j]) != s)
        ++j;
      require(j < moves.count);
      auto m = moves.items[j];
      quiet = cert::zero(p, m) ? 0 : quiet + 1;
      p = play(p, m);
      add(p);
    }
    std::ifstream in(file);
    require(bool(in));
    if (file.ends_with(".dag")) {
      cert::Replay graph{in};
      graph.verify(p, quiet);
      for (auto &[k, v] : graph.states) {
        Position q;
        std::memcpy(&q, k.data(), sizeof q);
        add(q);
      }
    } else {
      std::string json;
      require(bool(std::getline(in, json)) && in.peek() == EOF);
      Reader r{json};
      auto id = r.visit(p);
      require(r.s.empty() && pool[id].win == bool(p.side));
    }
    ++files;
  }
  minimize();
  require(pool[0].cost != inf);
  std::cerr << files << "," << pool.size() << "," << pool[0].cost << "\n";
  writeStrategy(std::cout);
} catch (std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
