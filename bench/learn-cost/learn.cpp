// Material-grouped cross-validation. Fit only on verified wins.
// Unresolved jobs consume work in scheduler simulation but never get labels.
#include "../../src/fen.hpp"
#ifdef COST_WDL
#include "../cost-wdl/augment.hpp"
#endif
#include <algorithm>
#include <array>
#include <cmath>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <map>
#include <numeric>
#include <random>
#include <vector>
using namespace anti;
using namespace std;
constexpr int folds = 5;
using IDs = vector<int>;
struct Row {
  int id, slots, proof, fold;
  vector<int> x;
  double target = 0, fit = 0, resid = 0, baseline = 0, offer = 0;
  int family = 0;
};
vector<Row> dataRows;

vector<int> features(const Position &p, const Moves &m) {
  // One root expansion and legal replies, no oracle or history inputs.
  int sum = 0, mn = 1000, mx = 0, forced = 0, repliesCapture = 0, terminal = 0,
      bestCapture = 1000;
  for (int i = 0; i < m.count; i++) {
    auto q = play(p, m.items[i]);
    auto next = legal(q);
    int z = next.count;
    sum += z;
    mn = min(mn, z);
    mx = max(mx, z);
    forced += z == 1;
    terminal += z == 0;
    if (z && (q.squares[next.items[0].to] ||
              (q.ep == next.items[0].to &&
               kind(q.squares[next.items[0].from]) == Pawn))) {
      repliesCapture++;
      bestCapture = min(bestCapture, z);
    }
  }
  vector<int> x = {sum,
                   m.count,
                   mn,
                   mx,
                   forced,
                   terminal,
                   repliesCapture,
                   bestCapture,
                   int(!!p.squares[m.items[0].to])};
  int closest = 10;
  for (int c = 0; c <= 1; c++) {
    int n = 0, adv = 0, edge = 0;
    array<int, 7> count{};
    for (int s = 0; s < 64; s++) {
      auto pc = p.squares[s];
      if (!pc || color(pc) != c)
        continue;
      n++;
      count[kind(pc)]++;
      edge += s % 8 == 0 || s % 8 == 7;
      if (kind(pc) == Pawn)
        adv = max(adv, c ? 7 - s / 8 : s / 8);
      for (int t = 0; t < 64; t++)
        if (p.squares[t] && color(p.squares[t]) != c)
          closest = min(closest, max(abs(t / 8 - s / 8), abs(t % 8 - s % 8)));
    }
    x.insert(x.end(), {n, adv, edge});
    x.insert(x.end(), count.begin() + 1, count.end());
  }
  x.push_back(closest);
#ifdef COST_WDL
  appendWdl(x, p, m);
#endif
  return x;
}
void require(bool ok) {
  if (!ok)
    throw runtime_error("input or split check failed");
}
void load(string path) {
  ifstream file(path);
  require(bool(file));
  map<int, pair<int, int>> obs;
  string line;
  while (getline(file, line)) {
    replace(line.begin(), line.end(), ',', ' ');
    istringstream s(line);
    int id, r, h;
    require(bool(s >> id >> r >> h) && r > 0 && h >= 0);
    require(obs.emplace(id, make_pair(r, h)).second);
  }
  map<string, IDs> groups;
  int id;
  string fen;
  while (cin >> id && getline(cin, fen)) {
    auto p = parse(fen);
    if (!p.side)
      continue;
    auto [slots, proof] = obs.at(id);
    obs.erase(id);
    auto m = legal(p);
    if (m.count < 2)
      continue; // do not count identical forced recaptures
    string group;
    for (auto pc : p.squares)
      if (pc)
        group += char(pc);
    sort(group.begin(), group.end());
    groups[group].push_back(dataRows.size());
    dataRows.push_back(
        {id, slots, proof, 0, features(p, m), log10(double(slots))});
  }
  require(obs.empty() && groups.size() >= folds);
  vector<IDs> families;
  for (auto &[key, ids] : groups)
    families.push_back(ids);
  stable_sort(families.begin(), families.end(),
              [](auto &a, auto &b) { return a.size() > b.size(); });
  array<int, folds> sizes{};
  int family = 0;
  for (auto &ids : families) {
    int f = min_element(sizes.begin(), sizes.end()) - sizes.begin();
    sizes[f] += ids.size();
    for (int i : ids) {
      auto &r = dataRows[i];
      r.fold = f;
      r.family = family;
      // Prefer a move that offers a capture, then fewer legal replies.
      r.offer = r.x[6] ? r.x[7] : 1000 + r.x[2];
    }
    ++family;
  }
  cerr << "material_groups=" << families.size() << " rows=" << dataRows.size()
       << " largest=" << families.front().size() << '\n';
}

// Fit a two-level regression tree to current residuals and add its
// prediction to both partitions. Splits see only solved training rows.
void tree(IDs train, const IDs &all, int depth) {
  double total = 0;
  for (int i : train)
    total += dataRows[i].resid;
  int feature = -1, bound = 0;
  double best = total * total / train.size() + 1e-10;
  if (depth)
    for (size_t j = 0; j < dataRows.front().x.size(); j++) {
      sort(train.begin(), train.end(), [j](int a, int b) {
        int x = dataRows[a].x[j], y = dataRows[b].x[j];
        return x == y ? a < b : x < y;
      });
      double left = 0;
      for (size_t k = 1; k < train.size(); k++) {
        left += dataRows[train[k - 1]].resid;
        if (k < 20 || train.size() - k < 20)
          continue;
        int cut = dataRows[train[k - 1]].x[j];
        if (cut == dataRows[train[k]].x[j])
          continue;
        double right = total - left;
        double score = left * left / k + right * right / (train.size() - k);
        if (score > best) {
          best = score;
          feature = int(j);
          bound = cut;
        }
      }
    }
  if (feature < 0) {
    double step = 0.1 * total / train.size();
    for (int i : all)
      dataRows[i].fit += step;
    return;
  }
  IDs t[2], a[2];
  for (int i : train)
    t[dataRows[i].x[feature] > bound].push_back(i);
  for (int i : all)
    a[dataRows[i].x[feature] > bound].push_back(i);
  for (int j = 0; j < 2; j++)
    tree(t[j], a[j], depth - 1);
}

vector<double> ranks(const vector<double> &v) {
  IDs ids(v.size());
  iota(ids.begin(), ids.end(), 0);
  sort(ids.begin(), ids.end(), [&](int a, int b) { return v[a] < v[b]; });
  vector<double> r(v.size());
  for (size_t i = 0, j; i < v.size(); i = j) {
    j = i + 1;
    while (j < v.size() && v[ids[i]] == v[ids[j]])
      j++;
    for (size_t k = i; k < j; k++)
      r[ids[k]] = (double(i) + j - v.size()) / 2;
  }
  return r;
}
double rho(const vector<double> &pred, const vector<double> &truth) {
  auto a = ranks(pred), b = ranks(truth);
  double aa = 0, bb = 0, ab = 0;
  for (size_t i = 0; i < a.size(); i++) {
    aa += a[i] * a[i];
    bb += b[i] * b[i];
    ab += a[i] * b[i];
  }
  return ab / sqrt(aa * bb);
}
int main(int argc, char **argv) try {
  if (argc != 3)
    throw runtime_error("learn observations.csv predictions.csv < tasks");
  load(argv[1]);
  ofstream output(argv[2]);
  require(bool(output));
  output << "id,fold,baseline_log10_slots,model_log10_slots,offer\n";
  IDs all(dataRows.size());
  iota(all.begin(), all.end(), 0);
  cout << fixed << setprecision(5);
  cout << "fold,rows,verified,mean_mae,base_mae,model_mae,base_rho,model_rho,"
          "budget,base_verified,model_verified,offers_verified,random_verified,"
          "within_pairs,base_correct,model_correct\n";
  for (int f = 0; f < folds; f++) {
    IDs train, test;
    double sx = 0, sy = 0, xx = 0, xy = 0;
    long long work = 0;
    for (int i : all) {
      auto &r = dataRows[i];
      if (r.fold == f) {
        test.push_back(i);
        work += r.slots;
        continue;
      }
      if (!r.proof)
        continue;
      train.push_back(i);
      double x = log10(1. + r.x[0]);
      sx += x;
      sy += r.target;
      xx += x * x;
      xy += x * r.target;
    }
    require(!train.empty());
    double mean = sy / train.size();
    double slope = (xy - sx * mean) / (xx - sx * sx / train.size());
    for (auto &r : dataRows) {
      r.fit = mean;
      r.baseline = mean + slope * (log10(1. + r.x[0]) - sx / train.size());
    }
    for (int round = 0; round < 64; round++) {
      for (int i : train)
        dataRows[i].resid = dataRows[i].target - dataRows[i].fit;
      tree(train, all, 2);
    }
    double ae = 0, be = 0, me = 0;
    vector<double> base, model, truth;
    for (int i : test) {
      auto &r = dataRows[i];
      output << r.id << ',' << f << ',' << setprecision(12) << r.baseline << ','
             << r.fit << ',' << r.offer << '\n';
      if (!r.proof)
        continue;
      truth.push_back(r.target);
      base.push_back(r.baseline);
      model.push_back(r.fit);
      ae += abs(mean - r.target);
      be += abs(r.baseline - r.target);
      me += abs(r.fit - r.target);
    }
    auto budget = work / 10;
    auto countWins = [&](const IDs &ids) {
      long long used = 0;
      int hits = 0;
      for (int i : ids) {
        used += dataRows[i].slots;
        if (used > budget)
          break;
        hits += dataRows[i].proof > 0;
      }
      return hits;
    };
    auto coverage = [&](double Row::*score) {
      auto ids = test;
      sort(ids.begin(), ids.end(), [&](int a, int b) {
        auto &x = dataRows[a];
        auto &y = dataRows[b];
        return x.*score == y.*score ? x.id < y.id : x.*score < y.*score;
      });
      return countWins(ids);
    };
    mt19937 rng(61023 + f);
    auto ids = test;
    double randomMean = 0;
    for (int j = 0; j < 256; j++) {
      shuffle(ids.begin(), ids.end(), rng);
      randomMean += countWins(ids) / 256.;
    }
    // Same material, unequal verified costs. Prediction ties get half credit.
    int pairs = 0;
    double correctBase = 0, correctModel = 0;
    for (int i : test)
      for (int j : test) {
        auto &a = dataRows[i];
        auto &b = dataRows[j];
        if (!a.proof || !b.proof || a.family != b.family || a.slots >= b.slots)
          continue;
        pairs++;
        correctBase +=
            (a.baseline < b.baseline) + .5 * (a.baseline == b.baseline);
        correctModel += (a.fit < b.fit) + .5 * (a.fit == b.fit);
      }
    auto n = truth.size();
    require(n > 1);
    cout << f << ',' << test.size() << ',' << n << ',' << ae / n << ','
         << be / n << ',' << me / n << ',' << rho(base, truth) << ','
         << rho(model, truth) << ',' << budget << ','
         << coverage(&Row::baseline) << ',' << coverage(&Row::fit) << ','
         << coverage(&Row::offer) << ',' << randomMean << ',' << pairs << ','
         << correctBase << ',' << correctModel << '\n';
  }
  return 0;
} catch (const exception &e) {
  cerr << e.what() << '\n';
  return 1;
}
