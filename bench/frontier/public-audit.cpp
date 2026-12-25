// Enumerate legal histories up to 14 plies for White-to-move study positions.
// Input is the key and FEN from critical.tsv or resolve.tsv. Output is the
// key, depth and concatenated UCI moves, with promotions in lower case.
#include "../../src/fen.hpp"
#include <algorithm>
#include <cstring>
#include <iostream>
#include <vector>
using namespace anti;
using namespace std;
unsigned char dist[1024][1024];
int code(int pc, int s) { return pc * 64 + s; }
// Relax captures and blockers to compute a lower bound for a single piece.
// A pawn may choose diagonal steps at will, including all five promotions.
void init() {
  memset(dist, 64, sizeof dist);
  for (int pc = 1; pc <= 14; pc++)
    if (kind(pc) && kind(pc) <= King)
      for (int s = 0; s < 64; s++) {
        int start = code(pc, s);
        auto d = dist[start];
        d[start] = 0;
        vector<int> nodes{start};
        for (unsigned i = 0; i < nodes.size(); ++i) {
          int x = nodes[i];
          if (d[x] >= 7)
            continue;
          Position p{};
          p.side = color(x / 64);
          p.squares[x % 64] = x / 64;
          auto list = legal(p);
          if (kind(x / 64) == Pawn) {
            for (int side : {-1, 1}) {
              int y = x % 64 / 8 + (p.side ? -1 : 1), file = x % 8 + side;
              if (inside(file, y))
                append(list, x % 64, y * 8 + file, !y || y == 7);
            }
          }
          for (int k = 0; k < list.count; k++) {
            auto m = list.items[k];
            int y =
                code(m.promotion ? m.promotion + (p.side << 3) : x / 64, m.to);
            if (d[y] > d[x] + 1) {
              d[y] = d[x] + 1;
              nodes.push_back(y);
            }
          }
        }
      }
}
long long seen, total;
bool found;
int need[2];
Position goal;
string key, path;
vector<int> targets;
string sq(int s) { return {char('a' + s % 8), char('1' + s / 8)}; }
void visit(Position p, int rem, int horizon) {
  if (++seen > 300000000)
    throw runtime_error("limit");
  int left[2] = {rem / 2, (rem + 1) / 2};
  int pieces[2][16], num[2] = {};
  for (int i = 0; i < 64; i++)
    if (int pc = p.squares[i]) {
      int c = color(pc);
      pieces[c][num[c]++] = code(pc, i);
    }
  // Only the opponent can remove material, at most one piece per turn.
  for (int c = 0; c < 2; c++)
    if (num[c] < need[c] || num[c] - need[c] > left[1 - c])
      return;
  // Distinct final pieces each spend their own moves. Independently choosing
  // their cheapest origins, allowing reuse, can only reduce the required sum.
  for (int x : targets)
    if (p.squares[x % 64] != x / 64) {
      int c = color(x / 64), d = 64;
      for (int j = 0; j < num[c]; j++)
        d = min<int>(d, dist[pieces[c][j]][x]);
      if ((left[c] -= d) < 0)
        return;
    }
  if (!rem) {
    if (!memcmp(goal.squares, p.squares, 64) && p.ep == goal.ep) {
      cout << key << '\t' << horizon << "\t" << path << "\n";
      total++;
      found |= path == key;
    }
    return;
  }
  auto list = legal(p);
  for (int i = 0; i < list.count; i++) {
    auto m = list.items[i];
    int n = path.size();
    path += sq(m.from) + sq(m.to);
    if (m.promotion)
      path += " pnbrqk"[m.promotion];
    visit(play(p, m), rem - 1, horizon);
    path.resize(n);
  }
}
int main() {
  init();
  string f;
  while (getline(cin, key, '\t') && getline(cin, f)) {
    seen = total = 0;
    need[0] = need[1] = 0;
    targets.clear();
    path.clear();
    goal = parse(f);
    for (int i = 0; i < 64; i++)
      if (int pc = goal.squares[i]) {
        need[color(pc)]++;
        targets.push_back(code(pc, i));
      }
    if (goal.side != 0 || !need[0] || !need[1])
      throw runtime_error("expected White to move, material on both sides");
    found = false;
    for (int horizon = 0; horizon <= 14; horizon += 2)
      visit(parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1"),
            horizon, horizon);
    if (!found)
      throw runtime_error("missing original path");
    cerr << key << " histories=" << total << endl;
  }
}
