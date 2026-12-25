#define FORTRESS_SEARCH
#define WIDE_DFPN
#define main unused_dag_main
#include "../frontier/dag.cpp"
#undef main
bool fortress(const Board &b) {
  constexpr Bits dark = 0xaa55aa55aa55aa55ull;
  if (!b.side[0] || !b.side[1] || b.pieces[Bishop] != (b.side[0] | b.side[1]))
    return false;
  return !(b.side[0] & ((b.side[1] & dark) ? dark : ~dark));
}
void dump(const Dag &d, U id, const Board &b) {
  if (fortress(b)) {
    std::cout << "=\n";
    return;
  }
  const Vertex &n = d.nodes[id];
  if ((b.turn ? n.dn : n.pn) || !n.head)
    throw std::runtime_error("missing strategy");
  for (U i = n.head; i; i = d.arcs[i].next) {
    auto arc = d.arcs[i];
    auto m = arc.move;
    if (!b.turn && d.nodes[arc.dest].dn)
      continue;
    std::cout << char('a' + m.from % 8) << char('1' + m.from / 8)
              << char('a' + m.to % 8) << char('1' + m.to / 8);
    if (m.promotion)
      std::cout << " pnbrqk"[m.promotion];
    std::cout << '\n';
    dump(d, arc.dest, b.after(m));
    if (!b.turn)
      return;
  }
}
int main(int argc, char **argv) {
  if (argc != 5)
    return 1;
  Board b(parse(argv[1]));
  Dag d(std::stoul(argv[2]), 19, std::stoul(argv[3]), 0, 0,
        std::stoul(argv[4]));
  d.visit(1, b, ceilingPN, ceilingPN, 0, 0);
  std::cerr << d.used << " " << d.nodes[1].pn << " " << d.nodes[1].dn << '\n';
  if (d.stop || (b.turn ? d.nodes[1].dn : d.nodes[1].pn))
    return 2;
  dump(d, 1, b);
}
