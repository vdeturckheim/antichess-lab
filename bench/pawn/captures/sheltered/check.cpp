// Reuse the Atlas 5 leaf index and antichess move generator. Compile the
// original checker separately to replay strategies following promotion.
// This entry point is never called. Renaming main removes its implicit return.
#if defined(__GNUC__)
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wreturn-type"
#endif
#define main mixed_replay
#include "../pair-check.cpp"
#undef main
#if defined(__GNUC__)
#pragma GCC diagnostic pop
#endif

// Verify that no legal reply to any promotion is an immediate capture.
// Inspect all ten children, including all White replies, without using
// a table or relying on the discovery code's attack test.
void inspect(const string &fen, int white, int left, int right, bool record) {
  check(fen.ends_with(" b - - 0 1"), "bad turn");
  auto p = parse(fen);
  int pawn = -1;
  for (int i = 0; i < 64; ++i) {
    if (int pc = p.squares[i]) {
      if (color(pc)) {
        check(pawn == -1 && kind(pc) == Pawn && i / 8 == 1, "bad pawn");
        pawn = i;
      } else {
        check(kind(pc) >= Knight, "bad White role");
        --white;
      }
    }
  }
  check(pawn != -1 && white == 0, "bad material");
  Moves moves = legal(p);
  check(moves.count == 10, "ten moves required");
  for (int i = 0; i < moves.count; ++i) {
    Move m = moves.items[i];
    check(m.promotion && p.squares[m.to], "expected promotion capture");
    Position child = play(p, m);
    Moves replies = legal(child);
    for (int j = 0; j < replies.count; ++j)
      check(!child.squares[replies.items[j].to], "immediate capture");
    if (record) {
      int pattern = m.to % 8 < pawn % 8 ? left : right;
      request(child, pattern & (1 << (m.promotion - Knight)));
    }
  }
}

int main(int argc, char **argv) try {
  check(argc == 2, "usage: check ordered.csv < five.csv");
  set<string> seen;
  string line;
  while (getline(cin, line)) {
    istringstream row(line);
    string l, r, fen;
    check(getline(row, l, ',') && getline(row, r, ',') && getline(row, fen), "bad row");
    int a = mask(l), b = mask(r);
    check(a == 31 || b == 31, "missing full set");
    int file = -1;
    auto p = parse(fen);
    for (int i = 9; i <= 11; i++)
      if (p.squares[i] == (8 | Pawn)) file = i - 8;
    check(file >= 1 && file <= 3, "not the canonical reflection");
    check(seen.emplace(reinterpret_cast<const char *>(p.squares), 64).second,
          "repeated placement");
    inspect(fen, 5, a, b, true);
  }
  check(seen.size() == 1250, "expected 1,250 distinct representatives");
  ifstream input(argv[1]);
  check(getline(input, line) && line == "code,left_wins,right_wins,minimum_white,fen", "header");
  int code = 0;
  while (getline(input, line)) {
    istringstream row(line);
    string key, l, r, n, fen;
    check(getline(row, key, ',') && getline(row, l, ',') && getline(row, r, ',')
          && getline(row, n, ',') && getline(row, fen), "bad ordered row");
    check(stoi(key) == code && code == mask(l) + 32 * mask(r), "wrong pattern");
    inspect(fen, stoi(n), mask(l), mask(r), false);
    ++code;
  }
  check(code == 1024, "missing pattern");
  for (auto &[name, rows] : requests)
    for (auto [index, win] : rows) cout << name << ' ' << index << ' ' << win << '\n';
  cerr << seen.size() << " distinct five-White diagrams up to reflection, "
       << requests.size() << " tables needed\n";
} catch (const exception &e) {
  cerr << e.what() << '\n';
  return 1;
}
