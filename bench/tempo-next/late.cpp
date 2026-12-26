// A second proof of the Ba6 win, this time with 88 prior quiet plies.
// Before conversion, decisions can depend on remaining time. Emit the
// entire prefix tree. After a capture the ordinary DAG is sufficient.
#define TEMPO_LIBRARY
#include "export.cpp"
#include <unordered_map>
unordered_map<U, int> choice;
int slower = 0;
bool feasible(const Position &p, int left) {
  if (!left)
    return false;
  auto id = (key(p) << 4) | left;
  if (choice.contains(id))
    return choice.at(id) >= 0;
  int d = rankOf(p);
  must(d);
  if (abs(d) > 85 + left)
    return false;
  Moves ml;
  ordered(p, ml);
  must(ml.count);
  int selected = d > 0 ? -1 : 0;
  for (int j = 0; j < ml.count; ++j) {
    auto m = ml.items[j];
    auto child = play(p, m);
    int v = rankOf(child);
    if (d > 0 && v >= 0)
      continue;
    if (d < 0)
      must(v > 0);
    bool ok =
        abs(v) <= 84 + left && (p.squares[m.to] || feasible(child, left - 1));
    if (d > 0 && ok) {
      selected = j;
      break;
    }
    if (d < 0 && !ok) {
      selected = -1;
      break;
    }
  }
  choice[id] = selected;
  return selected >= 0;
}
void emit(const Position &p, int left) {
  auto k = (key(p) << 4) | left;
  int pick = choice.at(k);
  must(pick >= 0);
  int d = rankOf(p);
  Moves ml;
  ordered(p, ml);
  if (d > 0) {
    cout.put(char(pick));
    ml.items[0] = ml.items[pick];
    ml.count = 1;
  }
  for (int j = 0; j < ml.count; ++j) {
    auto m = ml.items[j];
    auto q = play(p, m);
    int v = rankOf(q);
    if (d > 0 && v != 1 - d)
      ++slower;
    if (p.squares[m.to])
      dag(q, v);
    else
      emit(q, left - 1);
  }
}
int main(int argc, char **argv) try {
  must(argc == 2);
  layout = material("NBKvNK");
  init();
  load(argv[1], "NBKvNK");
  auto p = parse("8/6N1/B7/8/8/7n/8/1k5K w - - 88 1");
  must(rankOf(p) == 97 && feasible(p, 12));
  cout << "win\n";
  emit(p, 12);
  cerr << "chosen_slower=" << slower << " prefix_tests=" << choice.size()
       << "\n";
} catch (const exception &e) {
  cerr << e.what() << "\n";
  return 1;
}
