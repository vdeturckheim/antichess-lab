#include "common.hpp"
struct Trial {
  int issued, completed, seen = 0, checked = 0;
};
int main(int argc, char **argv) try {
  if (argc != 4)
    throw runtime_error("audit tasks trials.csv jobs.csv < wins.txt");
  ifstream tasks(argv[1]), trials(argv[2]), jobs(argv[3]);
  int id, seed, f;
  string line, arm;
  map<int, Position> boards;
  while (tasks >> id && getline(tasks, line)) {
    istringstream s(line);
    string a;
    int quiet;
    cert::check(bool(s >> a >> a >> a >> a >> quiet) && quiet == 0,
                "fresh parent");
    boards[id] = parse(line);
  }
  using Key = tuple<int, int, string>;
  map<Key, Trial> results;
  getline(trials, line);
  while (getline(trials, line)) {
    replace(line.begin(), line.end(), ',', ' ');
    int total, setup, n, nSearches, nWins, stop;
    istringstream row(line);
    cert::check(bool(row >> seed >> f >> arm >> total >> setup >> n >>
                     nSearches >> nWins >> stop),
                "trial");
    cert::check(results.emplace(Key{seed, f, arm}, Trial{n, nWins}).second,
                "trial key");
  }
  cert::check(results.size() == 30, "missing trial");
  map<string, set<int>> unique;
  map<string, int> hits, children;
  map<string, int> partition;
  set<tuple<int, string, int>> seen;
  getline(jobs, line);
  while (getline(jobs, line)) {
    replace(line.begin(), line.end(), ',', ' ');
    istringstream job(line);
    int size, verified, elapsed, ok;
    cert::check(bool(job >> seed >> f >> arm >> id >> size >> verified >>
                     elapsed >> ok),
                "job");
    auto &t = results.at({seed, f, arm});
    t.seen++;
    auto p = boards.at(id);
    auto ms = legal(p);
    cert::check(eligible(p) && ms.count == size &&
                    seen.emplace(seed, arm, id).second,
                "parent");
    auto [pos, added] = partition.emplace(material(p), f);
    cert::check(added || pos->second == f, "material split");
    cert::check(ok == (size == verified && elapsed <= 2500000), "deadline");
    if (!ok)
      continue;
    int a, b, c;
    string tag;
    cert::check(bool(getline(cin, line)) &&
                    bool(istringstream(line) >> a >> b >> tag >> c) &&
                    a == seed && b == f && tag == arm && c == id,
                "record");
    for (int j = 0; j < size; j++) {
      cert::check(bool(getline(cin, line)), "missing child");
      istringstream row(line);
      string move, codes, word;
      cert::check(bool(row >> a >> move) && a == id &&
                      move == cert::code(ms.items[j]),
                  "wrong White move");
      while (row >> word)
        codes += word + "\n";
      replay(p, ms.items[j], codes);
      children[arm]++;
    }
    hits[arm]++;
    t.checked++;
    unique[arm].insert(id);
  }
  cert::check(!getline(cin, line), "extra moves");
  for (auto &[k, t] : results)
    cert::check(t.seen == t.issued && t.checked == t.completed, "summary");
  for (auto &[arm, c] : hits)
    cout << arm << ',' << c << ',' << unique[arm].size() << ',' << children[arm]
         << '\n';
  return 0;
} catch (const exception &e) {
  cerr << e.what() << '\n';
  return 1;
}
