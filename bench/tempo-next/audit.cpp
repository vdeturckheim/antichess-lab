// Verify all marginal totals, paired depths, D4 multiplicities and trace
// monotonicity from published files. The strategy check is separate.
#include "../../src/fen.hpp"
#include <algorithm>
#include <array>
#include <fstream>
#include <iostream>
#include <map>
#include <set>
#include <vector>
using namespace std;
using namespace anti;
using I = long long;
using Grid = array<I, 9>;
void require(bool ok) {
  if (!ok)
    throw runtime_error("inconsistent census");
}
vector<vector<string>> read(string file, size_t width) {
  ifstream f(file);
  string s;
  require(bool(getline(f, s)));
  vector<vector<string>> rows;
  while (getline(f, s)) {
    istringstream r(s);
    rows.emplace_back();
    while (getline(r, s, ','))
      rows.back().push_back(s);
    require(rows.back().size() == width);
  }
  require(f.eof());
  return rows;
}
int main(int argc, char **argv) try {
  require(argc == 4);
  string here = string(argv[1]) + "/", five = string(argv[2]) + "/",
         old = string(argv[3]) + "/";
  map<string, Grid> base, fresh;
  Grid totals[2]{};
  for (auto &r : read(here + "counts.csv", 10)) {
    Grid g{};
    for (int j = 0; j < 9; ++j) {
      g[j] = stoll(r[j + 1]);
      require(g[j] >= 0 && g[j] % 4 == 0);
    }
    require(base.emplace(r[0], g).second);
  }
  require(base.size() == 875);
  fresh = base;
  set<string> high;
  set<pair<string, string>> seen;
  for (int pass = 0; pass < 2; ++pass) {
    seen.clear();
    if (pass) {
      I probes = 0;
      for (auto &r : read(here + "changes.csv", 13)) {
        require(high.erase(r[0]) == 1);
        probes += stoll(r[1]);
        I net = 0;
        auto &g = fresh.at(r[0]);
        for (int i = 0; i < 9; i++) {
          I d = stoll(r[i + 2]);
          g[i] += d;
          net += d;
          require(g[i] >= 0);
        }
        require(!net && stoll(r[2]) == -stoll(r[11]) &&
                stoll(r[10]) == -stoll(r[12]));
      }
      require(high.empty());
      cerr << "oracle_probes=" << probes << "\n";
    }
    auto &data = pass ? fresh : base;
    for (auto &r :
         read(pass ? old + "results/five-fresh.csv" : five + "results.csv",
              pass ? 14 : 8)) {
      require(seen.emplace(r[0], r[1]).second);
      if (!pass && stoi(r[5]) >= 100)
        high.insert(r[0]);
      const auto &g = data.at(r[0]);
      int a = r[1] == "w" ? 3 : 1, b = 4 - a;
      for (int k = 0; k < 3; ++k)
        require(g[a * k] + g[a * k + b] + g[a * k + 2 * b] ==
                stoll(r[4 + pass - k]));
    }
    require(seen.size() == 1750);
    for (auto &[m, g] : data)
      for (int k = 0; k < 9; k++)
        totals[pass][k] += g[k];
  }
  map<pair<string, string>, I> counts;
  map<string, int> best;
  map<tuple<string, string, int>, I> tie;
  for (auto &r : read(here + "spectrum.csv", 5)) {
    int d = stoi(r[2]);
    I amount = stoll(r[3]);
    require((r[1] == "WW" || r[1] == "LL") && d > 0 &&
            ((d & 1) == (r[1] == "LL")) && amount > 0 && amount % 4 == 0);
    require(tie.emplace(make_tuple(r[0], r[1], d), amount).second);
    counts[{r[0], r[1]}] += amount;
    best[r[1]] = max(best[r[1]], d);
  }
  for (auto &[m, g] : base) {
    require(counts[{m, "LL"}] == g[0] && counts[{m, "WW"}] == g[8]);
  }
  require(best.at("LL") == 53 && best.at("WW") == 94);
  set<string> boards;
  map<string, pair<string, int>> wanted;
  for (auto &r : read(here + "records.csv", 7)) {
    int d = min(stoi(r[5]), stoi(r[6]));
    require(d == best.at(r[1]));
    auto p = parse(r[4] + " w - - 0 1");
    set<string> orbit;
    for (int t = 0; t < 8; t++) {
      string cells(64, 0);
      for (int s = 0; s < 64; ++s) {
        int x = s % 8, y = s / 8;
        if (t & 1)
          swap(x, y);
        if (t & 2)
          x = 7 - x;
        if (t & 4)
          y = 7 - y;
        cells[x + 8 * y] = char(p.squares[s]);
      }
      orbit.insert(cells);
    }
    for (auto &x : orbit)
      require(boards.insert(x).second);
    require(orbit.size() == stoull(r[3]));
    tie.at({r[0], r[1], d}) -= orbit.size();
    for (int side : {0, 1})
      wanted[r[0] + "-" + r[2] + (side ? "-b" : "-w")] = {
          r[1] == "LL" ? "loss" : "win", stoi(r[5 + side])};
  }
  for (auto &[key, value] : tie)
    if (best.at(get<1>(key)) == get<2>(key))
      require(value == 0);
  for (auto &r : read(here + "proofs.csv", 8)) {
    auto [result, depth] = wanted.at(r[0]);
    require(r[2] == result && depth == stoi(r[3]) &&
            r[1] == (depth >= 100 ? "unclocked" : "fresh"));
    auto s = r[7];
    require(count(s.begin(), s.end(), ' ') + 1 == depth);
    wanted.erase(r[0]);
  }
  require(wanted.empty());
  map<int, int> last, clock;
  for (auto &r : read(here + "trace.csv", 6)) {
    int id = stoi(r[0]), h = stoi(r[1]), raw = stoi(r[2]), value = stoi(r[3]);
    if (!clock.contains(id))
      clock[id] = 100;
    require(--clock[id] == h && (!value || value >= raw) &&
            (!last[id] || (value && value <= last[id])));
    if (value && (!last[id] || last[id] != value))
      cerr << id << " h=" << h << " d=" << value << "\n";
    int first = stoi(r[4]), policy = stoi(r[5]);
    if (id == 48397548)
      require(raw == 146 && value == 0 && first == (h <= 90) && policy == 0);
    else if (id == 48398458)
      require(raw == 96 && value == (h <= 88 ? 96 : 0) && first == (h <= 90) &&
              policy == (h <= 70   ? 3
                         : h <= 78 ? 1
                                   : 0));
    else
      require(raw == 94 && value == (h <= 92 ? 94 : 0) && first == (h <= 92) &&
              policy == (h <= 92 ? 3 : 0));
    last[id] = value;
  }
  require(clock.size() == 4);
  for (auto &[id, h] : clock)
    require(!h);
  require(last.at(48397548) == 0 && last.at(48397549) == 94 &&
          last.at(48398458) == 96 && last.at(48398459) == 94);
  cout << "rule,LL,LD,LW,DL,DD,DW,WL,WD,WW,boards\n";
  for (int t = 0; t < 2; t++) {
    cout << (t ? "fresh" : "unclocked");
    I n = 0;
    for (auto v : totals[t]) {
      cout << "," << v;
      n += v;
    }
    cout << "," << n << "\n";
  }
} catch (const exception &e) {
  cerr << e.what() << "\n";
  return 1;
}
