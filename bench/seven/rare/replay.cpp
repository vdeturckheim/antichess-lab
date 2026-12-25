// Check closure by regenerating every legal move with the bitboard engine.
// For each side, share a single finite proof graph over all exit moves.
#define main unused_check_main
#include "../certs/check.cpp"
#undef main
#include <map>
#include <vector>
int main(int argc, char **argv) try {
  require(argc == 3, "usage: replay draws.fen exits.dag");
  ifstream list(argv[1]);
  vector<Board> states;
  map<U, int> ids;
  string line;
  while (getline(list, line)) {
    auto p = parse(line);
    int w = 0, k = 0;
    for (auto pc : p.squares) {
      w += pc == Rook;
      k += pc == (King | 8);
      require(!pc || pc == Rook || pc == (King | 8), "wrong piece");
    }
    require(w == 7 && k == 1 && line.ends_with(" - - 0 1"), "wrong diagram");
    states.emplace_back(p);
    require(ids.emplace(key(states.back()), int(states.size())).second,
            "duplicate");
  }
  require(states.size() == 80, "expected 80 distinct states");
  proof.open(argv[2]);
  require(proof.good(), "cannot read proof");
  cout << "row,move,next_row\n";
  for (int side : {0, 1}) {
    records.clear();
    decisions = 0;
    winner = side ^ 1;
    int exits = 0, edges = 0;
    for (auto &b : states) {
      if (b.turn != side)
        continue;
      MoveBuffer<MaxMoves> moves;
      expand(b, tables, moves);
      sort(moves.moves, moves.moves + moves.count, [](auto a, auto b) {
        return 64 * a.from + a.to < 64 * b.from + b.to;
      });
      int safe = 0;
      for (int i = 0; i < moves.count; ++i) {
        auto m = moves.moves[i];
        auto child = b.after(m);
        if (child.side[1] && ids.contains(key(child))) {
          ++safe;
          cout << ids.at(key(b)) << ',' << char('a' + m.from % 8)
               << 1 + m.from / 8 << char('a' + m.to % 8) << 1 + m.to / 8 << ','
               << ids.at(key(child)) << '\n';
        } else {
          visit(child, 0);
          ++exits;
        }
      }
      require(safe, "no drawing move");
      edges += safe;
    }
    cerr << "turn=" << side << " exits=" << exits << " safe=" << edges
         << " records=" << records.size() << " choices=" << decisions << '\n';
  }
  require(proof.peek() == EOF && !proof.bad(), "trailing data");
  return 0;
} catch (exception &e) {
  cerr << e.what() << '\n';
  return 1;
}
