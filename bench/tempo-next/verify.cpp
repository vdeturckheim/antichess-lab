// Standalone mixed-material DAG replay. No table access. Every defensive
// branch and terminal is regenerated with the bitboard move generator.
#include "../../src/board.hpp"
#include "../../src/fen.hpp"
#include <algorithm>
#include <bit>
#include <iostream>
#include <unordered_map>
using namespace std;
using namespace anti;
using U = uint64_t;
void require(bool x) {
  if (!x)
    throw runtime_error("invalid proof");
}
bool late = false;
int winner, limit = 100;
U decisions = 0, edges = 0;
unordered_map<U, int> nodes;
U packedId(const Board &b) {
  U id = 2 + b.turn;
  for (Bits x = b.side[0] | b.side[1]; x; x &= x - 1) {
    int j = low(x), type = 2;
    while (type <= 6 && !(b.pieces[type] & bit(j)))
      ++type;
    require(type <= 6);
    id = (id << 10) | ((type + ((b.side[1] & bit(j)) ? 8 : 0)) << 6) | j;
  }
  return id;
}
int verify(const Board &b, int depth) {
  require(depth < limit);
  bool prefix = late && popcount(b.side[0] | b.side[1]) == 5;
  if (prefix)
    require(depth < 12);
  if (!b.side[0] || !b.side[1]) {
    require(!b.side[winner]);
    return 0;
  }
  U id = packedId(b);
  auto [it, inserted] = nodes.emplace(id, -1);
  if (!inserted) {
    require(it->second >= 0);
    return it->second;
  }
  MoveBuffer<MaxMoves> ml;
  expand(b, tables, ml);
  int count = ml.count;
  require(count >= 0 && count < 256);
  if (!count) {
    require(winner == b.turn);
    return nodes.at(id) = 0;
  }
  sort(ml.moves, ml.moves + count, [](Move a, Move c) {
    return a.from == c.from ? a.to < c.to : a.from < c.from;
  });
  if (winner == b.turn) {
    int pick = cin.get();
    require(pick >= 0 && pick < count);
    ++decisions;
    ml.moves[0] = ml.moves[pick];
    count = 1;
  }
  int worst = 0;
  for (int i = 0; i < count; ++i) {
    ++edges;
    worst = max(worst, 1 + verify(b.after(ml.moves[i]), depth + 1));
  }
  if (prefix) {
    nodes.erase(id);
    return worst;
  }
  return nodes.at(id) = worst;
}
int main(int argc, char **argv) try {
  ios::sync_with_stdio(false);
  require(argc == 3);
  if (string(argv[2]) == "unclocked")
    limit = 256;
  else {
    late = string(argv[2]) == "late";
    require(late || string(argv[2]) == "fresh");
  }
  string fen = argv[1];
  require(fen.ends_with(late ? " - - 88 1" : " - - 0 1"));
  Board b(parse(fen));
  require(!b.pieces[Pawn] && popcount(b.side[0] | b.side[1]) == 5 &&
          b.side[0] && b.side[1]);
  string label;
  require(getline(cin, label) && (label == "win" || label == "loss"));
  winner = b.turn ^ (label == "loss");
  int d = verify(b, 0);
  require(d < limit && cin.peek() == EOF && !cin.bad());
  cout << label << "," << d << "," << nodes.size() << "," << decisions << ","
       << edges << "\n";
} catch (const exception &e) {
  cerr << e.what() << "\n";
  return 1;
}
