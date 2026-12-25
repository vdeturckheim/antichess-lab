// Find legal zero entries, omitting storage holes, and prove every exit.
#define main unused_export_main
#include "../certs/export.cpp"
#undef main
#include <fstream>
#include <set>
string fen(const Position &p) {
  string s;
  for (int y = 7; y >= 0; --y) {
    int empty = 0;
    for (int x = 0; x < 8; ++x) {
      int pc = p.squares[8 * y + x];
      if (!pc) {
        ++empty;
        continue;
      }
      if (empty)
        s += char('0' + empty);
      empty = 0;
      s += color(pc) ? 'k' : 'R';
    }
    if (empty)
      s += char('0' + empty);
    if (y)
      s += '/';
  }
  return s + (p.side ? " b" : " w") + " - - 0 1";
}
int main(int argc, char **argv) try {
  require(argc == 2, "find ranks-dir");
  tables.open_family(argv[1], parse("8/8/8/8/8/8/8/RRRRRRRk w - - 0 1"));
  set<string> states;
  U n = tables.c[64][7];
#pragma omp parallel for num_threads(8) schedule(dynamic)
  for (int bucket = 0; bucket < 16; ++bucket) {
    int king = bucket % 4 + 8 * (bucket / 4);
    U mask = 127;
    auto value = tables.value[7] + bucket * n * 2;
    for (U i = 0; i < n; ++i) {
      if (!(mask >> king & 1)) {
        for (int side = 0; side < 2; ++side)
          if (!value[2 * i + side]) {
            for (int flip : {0, 7, 56, 63}) {
              Position p{};
              p.side = side;
              p.squares[king ^ flip] = King | 8;
              for (U m = mask; m; m &= m - 1)
                p.squares[countr_zero(m) ^ flip] = Rook;
              require(tables.get(p).rank == 0, "index mismatch");
#pragma omp critical
              states.insert(fen(p));
            }
          }
      }
      U bit = mask & -mask, next = mask + bit;
      mask = next | (((next ^ mask) >> 2) >> countr_zero(bit));
    }
  }
  require(states.size() == 80, "wrong count");
  ofstream list("draws.fen");
  for (auto &s : states)
    list << s << '\n';
  for (int side = 0; side < 2; ++side) {
    emitted.clear();
    choices = 0;
    for (auto &s : states) {
      auto p = parse(s);
      if (p.side != side)
        continue;
      auto l = legal(p);
      sort(l.items, l.items + l.count, [](Move a, Move b) {
        return 64 * a.from + a.to < 64 * b.from + b.to;
      });
      int safe = 0;
      for (int j = 0; j < l.count; ++j) {
        auto child = play(p, l.items[j]);
        if (states.contains(fen(child)))
          ++safe;
        else {
          require(tables.get(child).rank > 0, "winning escape");
          dag(child, false);
        }
      }
      require(safe, "no draw");
    }
    cerr << "records=" << emitted.size() << " choices=" << choices << "\n";
  }
  return 0;
} catch (exception &e) {
  cerr << e.what() << '\n';
  return 1;
}
