// Table leaves are independently read from verified local rank archives.
// Independent square-array replay down to the five-piece Atlas boundary.
#include "../../../src/fen.hpp"
#include <algorithm>
#include <vector>
#include <array>
#include <fstream>
#include <iostream>
#include <map>
#include <set>
using namespace std;
using namespace anti;
#ifdef DECISIVE
constexpr bool decisive = true;
#else
constexpr bool decisive = false;
#endif

void check(bool ok, const string &why) {
  if (!ok) throw runtime_error(why);
}

string uci(Move m) {
  string s;
  for (int x : {m.from, m.to}) {
    s += char('a' + x % 8);
    s += char('1' + x / 8);
  }
  if (m.promotion) s += " pnbrqk"[m.promotion];
  return s;
}
int mask(const string &s) {
  if (s == "-") return 0;
  int n = 0;
  for (char c : s) {
    size_t i = string("NBRQK").find(c);
    check(i < 5 && n < (1 << i), "invalid mask");
    n += 1 << i;
  }
  check(n != 0, "empty field");
  return n;
}

// Compact every five-piece leaf into its rank table and record number.
// Atlas 5 anchors Black, then sorts equal White men by transformed square.
map<string, map<size_t, bool>> requests;
void request(const Position &p, bool win) {
  check(p.side == 0, "expected White after capture");
  vector<pair<int, int>> white;
  int black = -1, type = 0;
  for (int i = 0; i < 64; i++) {
    int pc = p.squares[i];
    if (!pc) continue;
    check(kind(pc) >= Knight, "unexpected pawn");
    if (color(pc)) {
      check(black < 0, "extra black piece");
      black = i;
      type = kind(pc);
    } else {
      white.emplace_back(kind(pc), i);
    }
  }
  check(black >= 0 && white.size() == 4, "bad leaf");
  int flip = ((black % 8 >= 4) ? 7 : 0) ^ ((black / 8 >= 4) ? 56 : 0);
  int anchor = black ^ flip;
  bool transpose = anchor % 8 < anchor / 8;
  auto fold = [&](int x) {
    x ^= flip;
    return transpose ? 8 * (x % 8) + x / 8 : x;
  };
  for (auto &w : white) w.second = fold(w.second);
  sort(white.begin(), white.end());
  anchor = fold(black);
  int x = anchor % 8, y = anchor / 8;
  size_t index = 4 * y - y * (y - 1) / 2 + x - y;
  string name;
  for (auto w : white) name += " PNBRQK"[w.first];
  name += "v";
  name += " PNBRQK"[type];
  for (int i = 3; i >= 0; --i) index = index * 65 + white[i].second;
  auto [it, inserted] = requests[name].emplace(index, win);
  check(inserted || it->second == win, "contradictory leaf");
}

size_t states = 0, repeats = 0;
struct Replay {
  bool win;
  istringstream choices;
  map<string, bool> seen;

  void visit(const Position &p, int depth) {
    check(depth <= 512, "depth");
    string key(reinterpret_cast<const char *>(p.squares), 64);
    key += char(p.side);
    auto [it, fresh] = seen.emplace(key, false);
    if (!fresh) {
      if (!it->second) {
        check(!win && !decisive, "circular win");
        repeats++;
      }
      return;
    }
    states++;
    Moves m = legal(p);
    if (!m.count) {
      check(bool(p.side) == win, "wrong stalemate");
    } else if (!p.side && p.squares[m.items[0].to]) {
      check(win, "White must take the last Black man");
    } else {
      sort(m.items, m.items + m.count, [](Move a, Move b) {
        return 64 * a.from + a.to < 64 * b.from + b.to;
      });
      bool choose = bool(p.side) == win;
      string chosen;
      if (choose) check(bool(choices >> chosen), "missing strategy choice");
      int used = 0;
      for (int i = 0; i < m.count; ++i) {
        Move a = m.items[i];
        if (choose && uci(a) != chosen) continue;
        used++;
        if (p.squares[a.to]) request(play(p, a), win);
        else visit(play(p, a), depth + 1);
      }
      check(used == (choose ? 1 : m.count), "illegal strategy choice");
    }
    it->second = true;
  }
};

int main(int argc, char **argv) try {
  if (argc == 3 && string(argv[1]) == "--leaves") {
    ifstream raw(argv[2], ios::binary);
    check(raw.is_open(), "missing rank table");
    size_t index;
    int win;
    size_t seen = 0;
    while (cin >> index >> win) {
      check(index < 11ULL * 65 * 65 * 65 * 65, "leaf beyond end");
      raw.seekg(4 * index);
      char bytes[2];
      check(bool(raw.read(bytes, 2)), "truncated leaf");
      int rank = (unsigned char)bytes[0] + 256 * int((signed char)bytes[1]);
      check(abs(rank) < 32000 && (!decisive || rank != 0) && (rank < 0) == win, "wrong Atlas outcome");
      ++seen;
    }
    check(seen && cin.eof(), "invalid leaf list");
    return 0;
  }
  check(argc == 2, "usage: pair-check mixed.csv < strategies");
  ifstream in(argv[1]);
  string line;
  check(getline(in, line) && line == "mask_a,mask_b,left_wins,right_wins,fen",
        "bad header");
  set<pair<int, int>> pairs;
  while (getline(in, line)) {
    istringstream row(line);
    string a, b, left, right, fen;
    check(getline(row, a, ',') && getline(row, b, ',') &&
          getline(row, left, ',') && getline(row, right, ',') &&
          getline(row, fen), "bad row");
    int l = mask(left), r = mask(right);
    check(mask(a) == min(l, r) && mask(b) == max(l, r), "wrong pair");
    check(pairs.emplace(mask(a), mask(b)).second, "duplicate");
    check(fen.ends_with(" b - - 0 1"), "wrong side or rights");
    Position p = parse(fen);
    int pawn = -1, white = 0;
    for (int i = 0; i < 64; ++i) {
      if (int pc = p.squares[i]) {
        if (color(pc)) {
          check(pawn < 0 && kind(pc) == Pawn && i / 8 == 1, "Black material");
          pawn = i;
        } else {
          check(kind(pc) >= Knight, "White material");
          white++;
        }
      }
    }
    check(white == 6 && pawn >= 0, "material");
    Moves m = legal(p);
    check(m.count == 10, "missing double promotion");
    sort(m.items, m.items + m.count, [](Move x, Move y) { return uci(x) < uci(y); });
    for (int i = 0; i < m.count; ++i) {
      Move x = m.items[i];
      check(x.promotion && p.squares[x.to], "expected promotion capture");
      int bits = x.to % 8 < pawn % 8 ? l : r;
      check(bool(getline(cin, line)), "missing promotion");
      Replay proof{bool(bits & (1 << (x.promotion - Knight))), istringstream(line), {}};
      string token;
      check(proof.choices >> token && token == uci(x), "wrong promotion");
      proof.visit(play(p, x), 0);
      check(!(proof.choices >> token), "extra choice");
    }
  }
  check(!pairs.empty() && !getline(cin, line), "empty or extra records");
  for (auto &[name, rows] : requests)
    for (auto [index, win] : rows) cout << name << ' ' << index << ' ' << win << '\n';
  cerr << pairs.size() << " pairs, " << states << " states, " << repeats
       << " safety back edges, " << requests.size() << " tables needed\n";
} catch (const exception &e) {
  cerr << e.what() << '\n';
  return 1;
}
