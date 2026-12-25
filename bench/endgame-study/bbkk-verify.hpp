// Forward audit using the general square-array move generator. A return of
// -1 means White cannot force a first capture with a winning continuation.
#include "../../src/antichess.hpp"
struct Record {
  int x, y, z;
  anti::Position p{};
  explicit Record(int key)
      : x(key / pairs % pairs), y(key % pairs), z(key / (pairs * pairs)) {
    p.squares[z] = 8 | anti::King;
    p.squares[duos[x].a] = p.squares[duos[x].b] = anti::Bishop;
    p.squares[duos[y].a] = p.squares[duos[y].b] = anti::King;
  }
  bool valid() const {
    return p.squares[z] == (8 | anti::King) &&
           p.squares[duos[x].a] == anti::Bishop &&
           p.squares[duos[x].b] == anti::Bishop;
  }
  static int lookup(int u, int side) {
    if (side)
      return missing[u] >= 128 ? missing[u] - 128 : -1;
    return won[u] ? won[u] : -1;
  }
  static int movePair(int old, int from, int to) {
    int other = duos[old].a == from ? duos[old].b : duos[old].a;
    return std::max(other, to) * (std::max(other, to) - 1) / 2 +
           std::min(other, to);
  }
  int next(anti::Move m) const {
    if (p.side)
      return code(x, y, m.to);
    if (p.squares[m.from] == anti::Bishop)
      return code(movePair(x, m.from, m.to), y, z);
    return code(x, movePair(y, m.from, m.to), z);
  }
  bool captureWins(anti::Move m) const {
    if (!p.side)
      return false;
    auto child = anti::play(p, m);
    int slot[3], n = 0;
    for (int type : {int(anti::Bishop), int(anti::King)})
      for (int t = 0; t < 64; ++t)
        if (child.squares[t] == type)
          slot[n++] = t;
    if (n != 3)
      throw std::runtime_error("bad capture");
    int k = 2 * (slot[0] + 65 * (m.to + 65 * (slot[1] + 65 * slot[2])));
    return (p.squares[m.to] == anti::King ? bbk : bkk)[k] > 0;
  }
  int best(int side, anti::Move &choice) {
    p.side = side;
    auto moves = anti::legal(p);
    int d = -1;
    for (int j = 0; j < moves.count; ++j) {
      auto m = moves.items[j];
      int v = -1;
      if (p.squares[m.to]) {
        if (captureWins(m))
          v = 0;
      } else {
        int u = lookup(next(m), 1 - side);
        if (u >= 0)
          v = 1 + u;
      }
      if (v < 0 && side)
        return -1;
      if (v >= 0 && (d < 0 || (side ? v > d : v < d))) {
        d = v;
        choice = m;
      }
    }
    return d;
  }
};
void forwardAudit() {
  int bad = 0;
  long long checked = 0;
#pragma omp parallel for schedule(dynamic, 32768) reduction(+ : bad, checked)
  for (int k = 0; k < slots; ++k) {
    Record r(k);
    if (!r.valid())
      continue;
    anti::Move dummy{};
    for (int side = 0; side < 2; ++side) {
      bad += r.best(side, dummy) != Record::lookup(k, side);
      ++checked;
    }
  }
  if (bad || checked != 457470720)
    throw std::runtime_error("forward errors=" + std::to_string(bad));
  std::cerr << "checked=" << checked << " mismatches=" << bad << "\n";
}
void line(const char *path) {
  // 7K/6K1/8/B7/8/8/8/k3B3 w - - 4 1
  int key = code(id[4][32], id[54][63], 0);
  std::ofstream out;
  out.exceptions(std::ios::failbit | std::ios::badbit);
  out.open(path);
  out << "ply,clock,quiet_plies_left,move,capture\n";
  auto sq = [](int s) {
    return std::string{char('a' + s % 8), char('1' + s / 8)};
  };
  for (int i = 0; i <= 95; ++i) {
    Record r(key);
    anti::Move m{};
    if (r.best(i % 2, m) != 95 - i || Record::lookup(key, i % 2) != 95 - i)
      throw std::runtime_error("bad line");
    bool capture = r.p.squares[m.to] != 0;
    if (capture != (i == 95))
      throw std::runtime_error("bad first capture");
    out << i + 1 << "," << 4 + i << "," << 95 - i << "," << sq(m.from)
        << sq(m.to) << "," << capture << "\n";
    if (!capture)
      key = r.next(m);
  }
}
