#include "export-body.hpp"
void ordered(const Position &p, Moves &ml) {
  ml = legal(p);
  sort(ml.items, ml.items + ml.count,
       [](Move a, Move b) { return 64 * a.from + a.to < 64 * b.from + b.to; });
}
void dag(const Position &p, int value) {
  if (abs(value) == 1)
    return;
  if (!known.insert(key(p)).second)
    return;
  Moves ml;
  ordered(p, ml);
  must(ml.count && ml.count < 256);
  if (value > 0) {
    int choice = -1, best = 1000;
    for (int j = 0; j < ml.count; ++j) {
      auto child = play(p, ml.items[j]);
      int v = rankOf(child);
      must(v >= 0 || -v >= value - 1);
      if (v != 1 - value)
        continue;
      int cost = known.contains(key(child)) ? 0 : legal(child).count;
      if (cost < best) {
        choice = j;
        best = cost;
        if (cost == 0)
          break;
      }
    }
    must(choice >= 0);
    cout.put(char(choice));
    dag(play(p, ml.items[choice]), 1 - value);
  } else {
    int maxRank = 0;
    for (int j = 0; j < ml.count; ++j) {
      auto child = play(p, ml.items[j]);
      int v = rankOf(child);
      must(v > 0 && v < -value);
      maxRank = max(maxRank, v);
      dag(child, v);
    }
    must(maxRank == -value - 1);
  }
}
void line(Position p, int v) {
  while (abs(v) > 1) {
    Moves ml;
    ordered(p, ml);
    int chosen = -1;
    for (int j = 0; j < ml.count; ++j) {
      auto q = play(p, ml.items[j]);
      int r = rankOf(q);
      if (v > 0)
        must(r >= 0 || -r >= v - 1);
      else
        must(r > 0 && r < -v);
      if (chosen == -1 && r == (v > 0 ? 1 - v : -1 - v))
        chosen = j;
    }
    must(chosen >= 0);
    cout << uci(ml.items[chosen]);
    p = play(p, ml.items[chosen]);
    v = rankOf(p);
    if (abs(v) > 1)
      cout << " ";
  }
  cout << "\n";
}
#ifndef TEMPO_LIBRARY
int main(int argc, char **argv) try {
  must(argc == 5);
  ios::sync_with_stdio(false);
  layout = material(argv[2]);
  init();
  load(argv[1], argv[2]);
  auto p = parse(argv[3]);
  int r = rankOf(p);
  must(r);
  cerr << argv[2] << " rank=" << r << endl;
  if (string(argv[4]) == "dag") {
    cout << (r > 0 ? "win" : "loss") << "\n";
    dag(p, r);
  } else {
    must(string(argv[4]) == "line");
    line(p, r);
  }
  cerr << "states=" << known.size() << "\n";
} catch (const exception &e) {
  cerr << e.what() << "\n";
  return 1;
}
#endif
