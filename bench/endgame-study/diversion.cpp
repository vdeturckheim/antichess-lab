// Find the moment an optimal 144-clock proof must depart from local DTM.
#define PRESERVE_LIBRARY
#include "../../src/fen.hpp"
#include "preserve.cpp"
bool succeeds(int id, int left, int total, Mode m) {
  mode = m;
  return prove(id, left, true, total);
}
int indexOf(const Position &p) {
  Five g = layout;
  int bk = 0;
  for (int i = 0; i < 64; i++)
    if (p.squares[i] == 8 + King)
      bk = i;
  bool taken[64]{};
  for (int j = 0; j < 5; j++) {
    int s = 0;
    while (s < 64 && (taken[s] || p.squares[s] != g.men[j]))
      ++s;
    if (s == 64)
      throw std::runtime_error("piece");
    taken[s] = true;
    g.sq[j] = s;
  }
  return refChild(g, Move{uint8_t(bk), uint8_t(bk), 0}, 1 - p.side);
}
std::string uci(Move m) {
  return std::string{char('a' + m.from % 8), char('1' + m.from / 8),
                     char('a' + m.to % 8), char('1' + m.to / 8)};
}
int main(int argc, char **argv) {
  if (argc != 2)
    throw std::runtime_error("usage: diversion NKKvRK.i16");
  std::ifstream f(argv[1], std::ios::binary);
  if (!f.read(reinterpret_cast<char *>(raw.data()), 2 * size5) ||
      f.peek() != EOF)
    throw std::runtime_error("rank");
  init();
  layout = material("NKKvRK");
  auto p = parse("7K/6K1/8/8/8/8/8/rk1N4 w - - 0 1");
  std::cout << "ply,clock,plies_left,dtm,move,via_move_dtm,within_deadline,"
               "selected\n";
  for (int ply = 0; ply < 144; ply++) {
    int u = indexOf(p), d = std::abs(raw[u]) - 1, left = 144 - ply,
        total = 176 - ply;
    if (!succeeds(u, left, total, Exact) || succeeds(u, left, total, Some))
      throw std::runtime_error("objective");
    auto ml = legal(p);
    int pick = -1;
    bool fork = false;
    for (int j = 0; j < ml.count; j++) {
      auto m = ml.items[j];
      if (p.squares[m.to])
        throw std::runtime_error("early capture");
      int v = indexOf(play(p, m));
      if (p.side) {
        if (!succeeds(v, left - 1, total - 1, Some)) {
          pick = j;
          break;
        }
      } else if (raw[v] == -d && succeeds(v, left - 1, total - 1, Exact)) {
        pick = j;
        break;
      }
    }
    if (pick < 0) {
      if (p.side)
        throw std::runtime_error("defense");
      fork = true;
      for (int j = 0; j < ml.count; j++) {
        auto m = ml.items[j];
        int v = indexOf(play(p, m));
        if (raw[v] < 0 && succeeds(v, left - 1, total - 1, Exact) &&
            (pick < 0 || raw[v] > raw[indexOf(play(p, ml.items[pick]))]))
          pick = j;
      }
    }
    if (pick < 0)
      throw std::runtime_error("no move");
    for (int j = 0; j < ml.count; j++) {
      if (!fork && j != pick)
        continue;
      auto m = ml.items[j];
      int v = indexOf(play(p, m));
      bool ok = (p.side ? raw[v] > 0 : raw[v] < 0) &&
                succeeds(v, left - 1, total - 1, Exact);
      std::cout << ply + 1 << "," << ply << "," << total << "," << d << ","
                << uci(m) << "," << (p.side ? raw[v] : -raw[v]) << "," << ok
                << "," << (j == pick) << "\n";
    }
    if (fork)
      return 0;
    p = play(p, ml.items[pick]);
  }
  throw std::runtime_error("no fork");
}
