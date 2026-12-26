// Exercise the production direct-mapped table. No search is necessary.
#define main embedded_dag_driver
#include "../../bench/frontier/dag.cpp"
#undef main

int main() {
  Dag d(64, 22, 5, 3, 1, 24);
  Board a(parse("r1b5/8/np2p3/8/4P3/7P/1p4P1/6NR w - - 0 19"));
  Board b(parse("r1b5/8/np2p3/8/4P2P/8/1p4P1/6NR w - - 0 19"));
  const U first = d.find(a, 0, 1, 1);
  const U second = d.find(b, 0, 1, 1);
  const U again = d.find(a, 0, 1, 1);
  if (first == second || again == second)
    return 1; // These boards are different even when they share a slot.
#ifdef ANTICHESS_MIXED_TT
  std::cout << "mixed: second board preserved the first entry\n";
  return first != again;
#else
  std::cout << "baseline: second board evicted the first entry\n";
  return first == again;
#endif
}
