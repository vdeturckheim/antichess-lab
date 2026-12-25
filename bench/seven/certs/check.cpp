// Table-free DAG replay. The exporter uses a square-array move generator.
// This checker uses bitboards, both for identity and to regenerate defenses.
#include "../../../src/board.hpp"
#include "../../../src/fen.hpp"
#include <algorithm>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <limits>
#include <stdexcept>
#include <unordered_map>
using namespace anti;
using namespace std;
using U = uint64_t;
void require(bool ok, const char *why) {
  if (!ok)
    throw runtime_error(why);
}
struct Summary {
  U expanded = 0;
  int depth = 0, quiet = 0;
};
unordered_map<U, Summary> records;
U decisions = 0;
ifstream proof;
int winner;
// Sentinel bit, black square, turn, then up to seven sorted White squares.
// No types needed after validating a homogeneous, pawn-free starting board.
U key(const Board &b) {
  U id = 128 + 2 * low(b.side[1]) + b.turn;
  for (Bits x = b.side[0]; x; x &= x - 1)
    id = id * 64 + low(x);
  return id;
}
int square(char x, char y) {
  require(x >= 'a' && x <= 'h' && y >= '1' && y <= '8', "invalid square");
  return x - 'a' + 8 * (y - '1');
}
Summary visit(const Board &b, int depth) {
  require(depth <= 512, "proof too deep");
  bool win = b.turn == winner;
  if (!b.side[0] || !b.side[1]) {
    require(!b.side[winner], "wrong terminal");
    return {1, 0, 0};
  }
  U id = key(b);
  if (auto it = records.find(id); it != records.end()) {
    require(it->second.expanded, "cycle");
    return it->second;
  }
  records.emplace(id, Summary{});
  MoveBuffer<MaxMoves> moves;
  expand(b, tables, moves);
  int n = moves.count;
  require(n >= 0 && n <= MaxMoves, "bad move count");
  if (!n) {
    require(win, "wrong stalemate");
    return records[id] = {1, 0, 0};
  }
  if (win) {
    string move;
    require(getline(proof, move) && move.size() == 4, "expected UCI move");
    int from = square(move[0], move[1]), to = square(move[2], move[3]);
    int j = 0;
    while (j < n && (moves.moves[j].from != from || moves.moves[j].to != to))
      ++j;
    require(j < n, "illegal move");
    moves.moves[0] = moves.moves[j];
    n = 1;
    ++decisions;
  } else
    sort(moves.moves, moves.moves + n, [](Move a, Move b) {
      if (a.from != b.from)
        return a.from < b.from;
      return a.to < b.to;
    });
  Summary s{1, 0, 0};
  for (int j = 0; j < n; j++) {
    auto m = moves.moves[j];
    auto child = visit(b.after(m), depth + 1);
    require(numeric_limits<U>::max() - s.expanded >= child.expanded,
            "expanded count overflow");
    s.expanded += child.expanded;
    s.depth = max(s.depth, 1 + child.depth);
    // Largest quiet prefix until the next capture, over every defense.
    // All paths entering this state must satisfy the same local bound.
    if (!(b.side[b.turn ^ 1] & bit(m.to)))
      s.quiet = max(s.quiet, 1 + child.quiet);
  }
  require(s.quiet < 99, "draw risk");
  return records[id] = s;
}
int main(int argc, char **argv) try {
  require(argc == 3, "usage: check 'FEN' proof.dag");
  auto pos = parse(argv[1]);
  Board root(pos);
  istringstream input(argv[1]);
  string a, b, c, d;
  int clock;
  require((input >> a >> b >> c >> d >> clock) && c == "-" && d == "-" &&
              clock >= 0 && clock < 99,
          "bad clock or rights");
  require(root.side[1] && !(root.side[1] & (root.side[1] - 1)),
          "expected one Black man");
  int n = 0, major = 0;
  for (auto pc : pos.squares)
    if (pc) {
      require(kind(pc) >= Knight, "pawn");
      if (!color(pc)) {
        require(!major || major == kind(pc), "mixed material");
        major = kind(pc);
        n++;
      }
    }
  require(n > 0 && n <= 7, "expected one to seven White men");
  proof.open(argv[2]);
  string label;
  require(getline(proof, label) && (label == "win" || label == "loss"),
          "bad result");
  winner = root.turn ^ (label == "loss");
  Summary result = visit(root, 0);
  require(clock + result.quiet < 99, "initial draw risk");
  require(result.depth <= 512, "proof too deep");
  require(proof.peek() == EOF && !proof.bad(), "trailing or unreadable input");
  cout << label << "," << result.expanded << "," << records.size() << ","
       << decisions << "," << result.depth << "\n";
  return 0;
} catch (const exception &e) {
  cerr << e.what() << '\n';
  return 1;
}
