// Rebuild the graph of reached boards, then allow Black to switch between
// any legal continuations that stay within the graph. Export only a finite
// strategy. Replay the stream separately to enforce repetition and clock.
#define MERGE_LIBRARY
#include "wide.hpp"
#include "../../bench/hard-search/strategy.hpp"
#define CERT_LIBRARY
#include "../../bench/hard-search/check-dag.cpp"

using namespace cert;
std::unordered_map<std::string, std::string> choices;

void visit(Position p) {
  if (!indexOf.try_emplace(key(p), pool.size()).second)
    return;
  pool.push_back(State{p, bool(p.side)});
  bool enemy = false;
  for (auto c : p.squares)
    if (c && color(c) != p.side)
      enemy = true;
  auto moves = legal(p);
  if (!enemy || !moves.count)
    return;
  if (p.side) {
    const auto &s = choices.at(identity(p));
    for (int i = 0; i < moves.count; ++i)
      if (code(moves.items[i]) == s) {
        visit(play(p, moves.items[i]));
        return;
      }
    throw std::runtime_error("illegal hint");
  }
  std::sort(moves.items, moves.items + moves.count,
            [](Move a, Move b) { return code(a) < code(b); });
  for (int i = 0; i < moves.count; ++i)
    visit(play(p, moves.items[i]));
}

int main(int argc, char **argv) {
  require(argc == 2);
  std::string row;
  while (std::getline(std::cin, row))
    choices[identity(parse(row))] = row.substr(row.rfind(' ') + 1);
  visit(parse(argv[1]));
  minimize();
  require(pool[0].cost < std::numeric_limits<uint64_t>::max());
  writeStrategy(std::cout);
}
