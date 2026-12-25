#include <climits>
// Reuse only position indexing and move generation from the rank exporter.
#define main unused_export_main
#include "../seven/certs/export.cpp"
#undef main

// White only has to refute a forced Black win. For a draw, recurrent
// positions are safe if every Black response stays in this strategy.
// A Black win instead needs strictly decreasing ranks.
bool blackWins;
bool valid(int r, int side) {
  return blackWins ? (side ? r > 0 : r < 0) : (side ? r <= 0 : r >= 0);
}
void prefix(const Position &p, int depth) {
  auto [key, r] = tables.get(p);
  require(valid(r, p.side), "wrong outcome");
  if (!emitted.insert(key).second)
    return;
  require(depth < 2000 && emitted.size() <= 5000000, "prefix too large");
  auto l = legal(p);
  if (!l.count || (p.squares[l.items[0].to] && (!p.side || (key >> 48) <= 6)))
    return; // White captures and seven-man captures are leaves
  if (bool(p.side) == blackWins) {
    Move pick{};
    int score = INT_MAX;
    for (int i = 0; i < l.count; ++i) {
      auto m = l.items[i];
      auto child = play(p, m);
      auto [id, rank] = tables.get(child);
      if (!valid(rank, child.side) || (blackWins && abs(rank) >= abs(r)))
        continue;
      auto replies = legal(child);
      int value = emitted.contains(id) || !replies.count ||
                          child.squares[replies.items[0].to]
                      ? 0
                      : (rank ? abs(rank) : 1000) * 1024 + replies.count;
      if (value < score) {
        score = value;
        pick = m;
        if (!score)
          break;
      }
    }
    require(score != INT_MAX, "missing choice");
    cout << uci(pick) << '\n';
    ++choices;
    prefix(play(p, pick), depth + 1);
  } else {
    sort(l.items, l.items + l.count, [](Move a, Move b) {
      return 64 * a.from + a.to < 64 * b.from + b.to;
    });
    for (int i = 0; i < l.count; ++i)
      prefix(play(p, l.items[i]), depth + 1);
  }
}
int main(int argc, char **argv) try {
  require(argc == 3, "usage: prefix DIR FEN");
  auto p = parse(argv[2]);
  tables.open_family(argv[1], p);
  int rank = tables.get(p).rank;
  require(!p.side, "expected White turn");
  blackWins = rank < 0;
  cerr << "rank=" << rank << " ";
  cout << (blackWins ? "black" : "safe") << '\n';
  prefix(p, 0);
  cerr << emitted.size() << " nodes " << choices << " moves\n";
} catch (const exception &e) {
  cerr << e.what() << '\n';
  return 1;
}
