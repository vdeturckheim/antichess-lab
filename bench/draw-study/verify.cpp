// Standalone unclocked antichess verifier for subsets of NBQK v q.
// Board order a8..h1 followed by side to move. No engine/tablebase dependency.
#include <algorithm>
#include <cmath>
#include <iostream>
#include <map>
#include <set>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>
using namespace std;
using Board = string;
void require(bool condition, const string &msg) {
  if (!condition)
    throw runtime_error(msg);
}
struct Claim {
  int rank;
  string choice;
};
map<Board, Claim> proof;

void read_row(const string &line) {
  istringstream in(line);
  string placement, side, a, b, c, d, extra;
  Claim value;
  require((in >> placement >> side >> a >> b >> c >> d >> value.rank >>
           value.choice) &&
              !(in >> extra) && (side == "w" || side == "b") && a == "-" &&
              b == "-" && c == "0" && d == "1" && value.rank >= -100 &&
              value.rank <= 100,
          "bad row");
  Board p;
  int files = 0, ranks = 1;
  for (char token : placement) {
    if (token == '/') {
      require(files == 8 && ranks < 8, "bad rank");
      files = 0;
      ranks++;
    } else if (token >= '1' && token <= '8') {
      files += token - '0';
      p.append(token - '0', '.');
    } else {
      require(string("NBQKq").find(token) != string::npos &&
                  p.find(token) == string::npos,
              "bad material");
      files++;
      p += token;
    }
  }
  require(files == 8 && ranks == 8 && p.find_first_not_of('.') != string::npos,
          "bad board");
  require(proof.emplace(p + side, value).second, "duplicate board");
}
string square(int i) { return {char('a' + i % 8), char('8' - i / 8)}; }
struct Move {
  int from, to;
  string name() const { return square(from) + square(to); }
  Board apply(Board p) const {
    p[to] = p[from];
    p[from] = '.';
    p[64] = p[64] == 'w' ? 'b' : 'w';
    return p;
  }
};
bool attacks(const Board &p, int i, int j) {
  int dx = j % 8 - i % 8, dy = j / 8 - i / 8;
  switch (p[i]) {
  case 'N':
    return dx * dx + dy * dy == 5;
  case 'K':
    return max(abs(dx), abs(dy)) == 1;
  case 'B':
    if (abs(dx) != abs(dy))
      return false;
    break;
  default:
    if (dx && dy && abs(dx) != abs(dy))
      return false;
  }
  int step = (dx > 0) - (dx < 0) + 8 * ((dy > 0) - (dy < 0));
  for (int k = i + step; k != j; k += step)
    if (p[k] != '.')
      return false;
  return true;
}
vector<Move> moves(const Board &p) {
  vector<Move> quiet, takes;
  auto own = [&](int i) {
    return p[i] != '.' && ((p[i] == 'q') == (p[64] == 'b'));
  };
  for (int i = 0; i < 64; i++)
    if (own(i))
      for (int j = 0; j < 64; j++)
        if (!own(j) && attacks(p, i, j))
          (p[j] == '.' ? quiet : takes).push_back({i, j});
  return takes.empty() ? quiet : takes;
}
vector<Board> images(const Board &p) {
  vector<Board> result;
  Board b = p;
  for (int t = 0; t < 8; t++) {
    result.push_back(b);
    Board next = b;
    for (int i = 0; i < 64; i++) {
      int x = i % 8, y = i / 8;
      next[t == 3 ? y * 8 + 7 - x : x * 8 + 7 - y] = b[i];
    }
    b = next;
  }
  return result;
}
map<Board, map<string, char>> saving;
set<Board> seen;
vector<Board> pending;
void verify(const Board &p) {
  auto [v, choice] = proof.at(p);
  auto legal = moves(p);
  bool enemy = p[64] == 'w' ? p.find('q') != string::npos
                            : p.find_first_of("NBQK") != string::npos;
  if (!enemy || legal.empty()) {
    require(v == (enemy ? 1 : -1) && choice == "-", "bad terminal");
    return;
  }
  require(v > 0 || choice == "-", "unexpected choice");
  int checked = 0;
  for (auto m : legal) {
    if (v > 0 && m.name() != choice)
      continue;
    Board child = m.apply(p);
    require(proof.contains(child), "missing reply " + m.name());
    int w = proof.at(child).rank;
    if (v == 0) {
      require(w >= 0, "draw has winning move");
      if (!w)
        saving[p][m.name()] = p[m.to];
    } else
      require(v * w < 0 && abs(w) < abs(v), "bad decisive rank");
    pending.push_back(child);
    checked++;
  }
  require(checked > 0, "illegal winning move");
  if (v == 0)
    require(!saving[p].empty(), "draw has no escape");
}
void check_shuttle(Board p, vector<string> line) {
  for (const string &action : line) {
    const auto &options = saving.at(p);
    require(options.contains(action), "missing study move");
    if (options.size() > 1)
      require(options.size() == 2 && options.contains("b4a4") &&
                  options.contains("b4b8"),
              "unexpected fork");
    for (auto m : moves(p))
      if (m.name() == action) {
        p = m.apply(p);
        break;
      }
  }
}
// Compute the transitive closure of draw-preserving moves only. The graph is
// small, so the SCC definition via mutual reachability suffices.
void classify(const vector<Board> &white, const vector<Board> &black) {
  map<Board, set<Board>> reach;
  for (auto &[p, choices] : saving) {
    auto &found = reach[p];
    vector<Board> stack{p};
    while (!stack.empty()) {
      Board q = stack.back();
      stack.pop_back();
      for (auto m : moves(q))
        if (saving.at(q).contains(m.name())) {
          Board child = m.apply(q);
          if (found.insert(child).second)
            stack.push_back(child);
        }
    }
  }
  using Component = set<Board>;
  map<Board, string> recurrent;
  map<string, Component> representative;
  for (auto &[p, descendants] : reach) {
    if (!descendants.contains(p))
      continue;
    // Apply the same symmetry to every state of an SCC before comparing.
    vector<Component> variants(8);
    for (const auto &q : descendants)
      if (reach.at(q).contains(p)) {
        auto transformed = images(q);
        for (int i = 0; i < 8; i++)
          variants[i].insert(transformed[i]);
      }
    Component canonical = *min_element(variants.begin(), variants.end());
    string name;
    for (char c : string("NBQK"))
      if (p.find(c) != string::npos)
        name += c;
    name += "vQ/" + to_string(canonical.size());
    auto [it, inserted] = representative.emplace(name, canonical);
    require(inserted || it->second == canonical,
            "more than one SCC shape per label");
    recurrent[p] = name;
  }
  map<string, int> counts;
  for (auto *roots : {&white, &black})
    for (auto &p : *roots) {
      set<string> destinations;
      for (auto &q : reach.at(p))
        if (recurrent.contains(q))
          destinations.insert(recurrent.at(q));
      require(destinations.size() == 1, "ambiguous recurrent family");
      string group = p[64] == 'w'
                         ? "White"
                         : "Black x" + string(1, saving.at(p).begin()->second);
      counts[group + " -> " + *destinations.begin()]++;
    }
  require(representative.size() == 4, "unexpected SCC count up to symmetry");
  for (auto &[family, n] : counts)
    cout << family << "   " << n << " orbits\n";
}
int main() try {
  string line;
  while (getline(cin, line))
    read_row(line);
  vector<Board> black;
  set<Board> distinct;
  for (const auto &[p, v] : proof)
    if (!v.rank && count(p.begin(), p.end(), '.') == 59) {
      pending.push_back(p);
      for (auto &image : images(p))
        require(distinct.insert(image).second, "duplicate orbit");
      if (p[64] == 'b')
        black.push_back(p);
    }
  require(black.size() == 580 && pending.size() == 584 &&
              distinct.size() == 584 * 8,
          "orbit totals");
  vector<Board> white;
  for (int q : {1, 17})
    for (int k : {23, 31}) {
      Board p(64, '.');
      p[8] = 'B';
      p[62] = 'N';
      p[56] = 'q';
      p[q] = 'Q';
      p[k] = 'K';
      require(proof.at(p + "w").rank == 0, "expected White draw");
      white.push_back(p + "w");
      auto win = proof.at(p + "b");
      require(win.rank == 3 && win.choice == "a1g1", "expected reverse win");
      pending.push_back(p + "b");
    }
  while (!pending.empty()) {
    auto p = pending.back();
    pending.pop_back();
    if (seen.insert(p).second)
      verify(p);
  }
  require(seen.size() == proof.size(), "unreachable row");
  map<char, int> takes;
  for (const auto &p : black) {
    auto &options = saving.at(p);
    require(options.size() == 1, "expected unique saving capture");
    takes[options.begin()->second]++;
  }
  require(takes['Q'] == 550 && takes['B'] == 30, "capture totals");
  for (const auto &p : white)
    for (string reply : {"b4a4", "b4b8"}) {
      check_shuttle(p, {square(p.find('Q')) + "b1", "a1b1", "a7b8", "b1b8",
                        square(p.find('K')) + "g6", "b8b4", "g6h6", reply,
                        "h6g6", reply.substr(2) + "b4", "g6h6"});
    }
  cout << seen.size() << " verified positions, " << saving.size()
       << " draws including descendants\n"
       << "White: 4 orbits (32 placements), both shuttle routes and reverse "
          "wins checked\n"
       << "Black: 580 orbits (4640 placements), 550 xQ and 30 xB only moves\n";
  classify(white, black);
} catch (const exception &e) {
  cerr << "rejected: " << e.what() << '\n';
  return 1;
}
