// Check jobs against the time limit and replay every credited Black proof.
#define CERT_LIBRARY
#include "../hard-search/check-dag.cpp"
#include <map>
#include <set>
using namespace anti;
using namespace std;
struct Trial {
  int setup, issued, wins, stop, n = 0, v = 0;
  int last = 0;
  set<int> seen;
};
int main(int argc, char **argv) try {
  if (argc != 4)
    throw runtime_error("audit tasks trials.csv jobs.csv < wins.txt");
  map<int, Position> boards;
  string line, fen, arm;
  int id, seed, fold;
  ifstream src(argv[1]), trials(argv[2]), jobs(argv[3]);
  while (src >> id && getline(src, fen)) {
    istringstream f(fen);
    string s;
    int clock;
    cert::check(bool(f >> s >> s >> s >> s >> clock) && clock == 0, "clock");
    boards[id] = parse(fen);
  }
  using Key = tuple<int, int, string>;
  map<Key, Trial> ts;
  getline(trials, line);
  while (getline(trials, line)) {
    replace(line.begin(), line.end(), ',', ' ');
    istringstream row(line);
    Trial t;
    cert::check(bool(row >> seed >> fold >> arm >> t.setup >> t.issued >>
                     t.wins >> t.stop),
                "trial");
    cert::check((seed == 89 || seed == 120 || seed == 151) && fold >= 0 &&
                    fold < 5 && (arm == "learned" || arm == "offer"),
                "trial key");
    cert::check(ts.emplace(Key{seed, fold, arm}, t).second, "duplicate trial");
  }
  cert::check(ts.size() == 30, "trial count");
  map<string, int> count;
  map<string, set<int>> unique;
  getline(jobs, line);
  while (getline(jobs, line)) {
    replace(line.begin(), line.end(), ',', ' ');
    istringstream row(line);
    int us, states;
    cert::check(bool(row >> seed >> fold >> arm >> id >> us >> states), "job");
    auto &t = ts.at({seed, fold, arm});
    cert::check(t.seen.insert(id).second && us >= t.setup && us >= t.last &&
                    us <= t.stop && t.last < 2500000,
                "timestamp or duplicate");
    t.last = us;
    t.n++;
    auto p = boards.at(id);
    cert::check(p.side && legal(p).count >= 2, "Black target");
    if (!states || us > 2500000)
      continue;
    cert::check(bool(getline(cin, line)), "proof");
    istringstream in(line);
    int a, b, c;
    string label, m;
    cert::check(bool(in >> a >> b >> label >> c) && a == seed && b == fold &&
                    label == arm && c == id,
                "wrong proof");
    string moves;
    while (in >> m)
      moves += m + "\n";
    istringstream codes(moves);
    cert::Replay check{codes};
    check.verify(p, 0);
    cert::check(check.states.size() == size_t(states), "replay count");
    t.v++;
    count[arm]++;
    unique[arm].insert(id);
  }
  for (auto &[key, t] : ts)
    cert::check(t.issued == t.n && t.wins == t.v, "summary mismatch");
  cert::check(!getline(cin, line), "extra decisions");
  for (auto &[arm, n] : count)
    cout << arm << "," << n << "," << unique[arm].size() << '\n';
  return 0;
} catch (const exception &e) {
  cerr << e.what() << '\n';
  return 1;
}
