// Offline accounting and legal replay. Rank optimality is checked by the
// separate full-table audit. Winner strategies are replayed with certs/check.
#include "../../../src/board.hpp"
#include "../../../src/fen.hpp"
#include <algorithm>
#include <array>
#include <bit>
#include <fstream>
#include <iostream>
#include <map>
#include <set>
#include <tuple>
#include <vector>
using namespace std;
using namespace anti;
using U = uint64_t;
using Counts = array<U, 9>;
using Key = pair<string, string>;
string types = " PNBRQK";
void must(bool v) {
  if (!v)
    throw runtime_error("check failed");
}
vector<vector<string>> read(string path, size_t width) {
  ifstream f(path);
  string s;
  must(bool(getline(f, s)));
  vector<vector<string>> rows;
  while (getline(f, s)) {
    rows.emplace_back();
    istringstream r(s);
    string x;
    while (getline(r, x, ','))
      rows.back().push_back(x);
    must(rows.back().size() == width);
  }
  must(f.eof());
  return rows;
}
U num(const string &s) {
  size_t z;
  auto n = stoull(s, &z);
  must(z == s.size());
  return n;
}
U choose(int n, int k) {
  if (n < k)
    return 0;
  U r = 1;
  for (int i = 0; i < k; i++)
    r = r * (n - i) / (i + 1);
  return r;
}
U indexOf(Board b, const string &name) {
  int k = low(b.side[1]);
  must(b.side[1] == bit(k) && b.pieces[types.find(name.back())] & bit(k));
  must((b.pieces[types.find(name.front())] & b.side[0]) == b.side[0]);
  int flip = (k % 8 < 4 ? 0 : 7) ^ (k < 32 ? 0 : 56);
  k ^= flip;
  U row = 0, n = 0;
  for (int j = 0; j < 64; ++j)
    if (bit(j ^ flip) & b.side[0])
      row += choose(j, ++n);
  must(n + 2 == name.size());
  return 2 * (row + choose(64, n) * (k % 8 + 4 * (k / 8)));
}
U placements(const string &material) {
  return 64 * choose(63, material.size() - 2);
}
U positions = 0, edges = 0;
void replay(const vector<string> &r, int side) {
  auto p = parse(r[5] + (side ? " b" : " w") + " - - 0 1");
  Board b(p);
  must(indexOf(b, r[0]) == num(r[4]));
  U d = num(r[6 + 2 * side]);
  bool win = r[1] == "WW";
  must((d % 2 == 0) == win);
  istringstream path(r[7 + 2 * side]);
  U clock = 0;
  set<array<Bits, 3>> history;
  for (U i = 0; i < d; ++i) {
    string move;
    must(bool(path >> move));
    must(history.insert({b.side[0], b.side[1], Bits(b.turn)}).second);
    MoveBuffer<MaxMoves> ml;
    expand(b, tables, ml);
    must(ml.count > 0 && ml.count <= MaxMoves);
    edges += ml.count;
    ++positions;
    bool found = false;
    Board next;
    for (int j = 0; j < ml.count; ++j) {
      auto m = ml.moves[j];
      string u = {char('a' + m.from % 8), char('1' + m.from / 8),
                  char('a' + m.to % 8), char('1' + m.to / 8)};
      if (move != u)
        continue;
      must(!found);
      found = true;
      next = b.after(m);
      clock = b.side[1 - b.turn] & bit(m.to) ? 0 : clock + 1;
      must(clock < 100);
    }
    must(found);
    b = next;
  }
  string extra;
  must(!(path >> extra) && !b.side[b.turn] && b.side[1 - b.turn]);
}
int main(int argc, char **argv) try {
  must(argc == 3);
  string root = string(argv[1]) + "/", base = string(argv[2]) + "/";
  map<string, Counts> grid;
  Counts sums[8]{};
  for (auto &r : read(root + "counts.csv", 10)) {
    Counts arr{};
    U boards = 0;
    int k = r[0].size() - 2;
    must(k >= 1 && k <= 7);
    for (int j = 0; j < 9; ++j) {
      U v = num(r[j + 1]);
      arr[j] = v;
      boards += v;
      must(v % 4 == 0);
      sums[k][j] += v;
      sums[0][j] += v;
    }
    must(boards == placements(r[0]) && grid.emplace(r[0], arr).second);
  }
  must(grid.size() == 175);
  set<Key> sides;
  for (string part : {"results", "large"})
    for (auto &r : read(base + part + "/results.csv", 8)) {
      auto a = grid.at(r[0]);
      must(sides.emplace(r[0], r[1]).second);
      int x = r[1] == "w" ? 3 : 1, y = 4 - x;
      for (int d = 0; d < 3; ++d)
        must(a[d * x] + a[d * x + y] + a[d * x + 2 * y] == num(r[4 - d]));
    }
  must(sides.size() == 350);
  struct Bin {
    U count = 0, depth = 0, ties = 0, first = 0;
  };
  map<Key, Bin> peaks;
  map<string, U> record;
  for (auto &r : read(root + "spectrum.csv", 5)) {
    auto &b = peaks[{r[0], r[1]}];
    must(num(r[2]) > b.depth && num(r[3]) % 4 == 0);
    must((num(r[2]) % 2 == 1) == (r[1] == "LL"));
    b.depth = num(r[2]);
    b.ties = num(r[3]);
    b.first = num(r[4]);
    b.count += b.ties;
    record[r[1]] = max(record[r[1]], b.depth);
  }
  for (auto &[m, c] : grid)
    for (auto g : {0, 8}) {
      Key k = {m, g ? "WW" : "LL"};
      if (c[g])
        must(peaks.at(k).count == c[g]);
      else
        must(!peaks.contains(k));
    }
  map<Key, U> remaining;
  set<Key> samples;
  for (auto &r : read(root + "examples.csv", 10)) {
    Key k = {r[0], r[1]};
    must(samples.insert(k).second);
    auto b = peaks.at(k);
    must(b.depth == num(r[2]) && b.ties == num(r[3]) && b.first == num(r[4]));
    must(b.depth == min(num(r[6]), num(r[8])));
    if (b.depth == record[r[1]] || r[0] == "KKKvR")
      remaining[k] = b.ties;
    replay(r, 0);
    replay(r, 1);
  }
  must(samples.size() == peaks.size());
  set<string> placementsSeen;
  map<tuple<string, string, string>, pair<string, U>> expected;
  for (auto &r : read(root + "orbits.csv", 11)) {
    Key key = {r[0], r[1]};
    U w = num(r[5]), b = num(r[6]);
    must(min(w, b) == peaks.at(key).depth);
    auto p = parse(r[4] + " w - - 0 1");
    must(indexOf(Board(p), r[0]) == num(r[2]));
    set<string> orbit;
    for (int transform = 0; transform < 8; ++transform) {
      string cells(64, 0);
      Position q;
      for (int i = 0; i < 64; ++i) {
        int x = i % 8, y = i / 8;
        if (transform & 1)
          x = 7 - x;
        if (transform & 2)
          y = 7 - y;
        if (transform & 4)
          swap(x, y);
        cells[8 * y + x] = q.squares[8 * y + x] = p.squares[i];
      }
      must(indexOf(Board(q), r[0]) >= num(r[2]));
      orbit.insert(cells);
    }
    must(orbit.size() == num(r[3]));
    for (auto &key : orbit)
      must(placementsSeen.insert(key).second);
    auto &left = remaining.at(key);
    must(left >= orbit.size());
    left -= orbit.size();
    for (int s = 0; s < 2; ++s) {
      p.side = s;
      Board board(p);
      MoveBuffer<MaxMoves> list;
      expand(board, tables, list);
      must(list.count > 0 && U(list.count) == num(r[7 + 2 * s]));
      for (int i = 0; i < list.count; ++i)
        must(bool(board.side[1 - s] & bit(list.moves[i].to)) ==
             num(r[8 + 2 * s]));
      expected[{r[0], r[2], s ? "b" : "w"}] = {r[1] == "LL" ? "loss" : "win",
                                               s ? b : w};
    }
  }
  for (auto &[k, v] : remaining)
    must(!v);
  for (auto &r : read(root + "proofs.csv", 8)) {
    auto key = make_tuple(r[0], r[1], r[2]);
    auto pred = expected.at(key);
    must(pred.first == r[3] && pred.second == num(r[7]));
    expected.erase(key);
  }
  must(expected.empty());
  U seenP = 0, seenE = 0;
  set<string> pairs;
  for (auto &r : read(root + "checks.csv", 3)) {
    must(pairs.insert(r[0]).second);
    seenP += num(r[1]);
    seenE += num(r[2]);
  }
  must(pairs.size() == 25 && positions == seenP && edges == seenE);
  cerr << "examples=" << samples.size() << " line_plies=" << positions
       << " alternatives_including_played=" << edges
       << " top_LL=" << record.at("LL") << " top_WW=" << record.at("WW")
       << " covered_orbit_boards=" << placementsSeen.size() << "\n";
  cout << "white_count,placements,LL,LD,LW,DL,DD,DW,WL,WD,WW\n";
  for (int i = 7; i >= 0; --i) {
    U z = 0;
    for (auto v : sums[i])
      z += v;
    cout << (i ? to_string(i) : "all") << "," << z;
    for (auto v : sums[i])
      cout << "," << v;
    cout << "\n";
  }
} catch (const exception &e) {
  cerr << e.what() << "\n";
  return 1;
}
