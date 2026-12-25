// Build an artificial detour before an independently verified strategy.
// The detour by itself is deliberately not a complete strategy.
#define HARD_SHORTCUT
#define main compact_main
#include "compact.cpp"
#undef main
int main() {
  Position p =
      parse("rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b - e3 0 1");
  Compact c(50000, 16, 6, 0);
  c.visit(1, Board(p), infinity, infinity, 0);
  if (c.tree[1].pn)
    return 1;
  c.proof.resize(5);
  c.extract(1, 4);
  auto &nodes = c.proof;
  auto q = p;
  U id = 0;
  for (auto key : {"g8h6", "b1a3", "h6g8", "a3b1"}) {
    auto moves = legal(q);
    int j = 0;
    while (j < moves.count && uci(moves.items[j]) != key)
      ++j;
    if (j == moves.count)
      return 2;
    auto move = moves.items[j];
    nodes[id].count = 1;
    nodes[id].first = id + 1;
    nodes[id].proof = q.side ? 0 : infinity;
    nodes[id].disproof = q.side ? infinity : 0;
    nodes[++id].move = move;
    q = play(q, move);
  }
  std::ostringstream out;
  try {
    Verifier{nodes}.check(0, p, 0, out);
    return 3;
  } catch (const DrawRisk &) {
  }
  Shortcut repair{nodes, {}};
  repair.walk(0, p);
  if (repair.removed != 1)
    return 4;
  Verifier v{nodes};
  v.check(0, p, 0, std::cout);
  std::cout << '\n';
  if (v.checked != 255)
    return 5;
  try {
    Verifier{nodes}.check(0, p, 99, out);
    return 6;
  } catch (const DrawRisk &) {
  }
  auto ep = parse("8/8/8/3pP3/8/8/8/8 w - d6 0 1");
  auto expired = ep;
  expired.ep = -1;
  if (Shortcut::compatible(ep, expired))
    return 7;
}
