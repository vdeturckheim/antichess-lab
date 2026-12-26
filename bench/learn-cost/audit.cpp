// Independently replay all successful jobs in a scheduling ledger.
#define CERT_LIBRARY
#include "../hard-search/check-dag.cpp"
#include <map>
#include <set>
#include <sstream>
using namespace anti;
using namespace std;
int main(int argc, char **argv) try {
  if (argc != 3)
    throw runtime_error("audit tasks live.csv < choices.tsv");
  ifstream boards(argv[1]), log(argv[2]);
  string line, fen;
  int id;
  map<int, Position> tasks;
  while (boards >> id && getline(boards, fen)) {
    string a, b, c, d;
    int clock;
    istringstream f(fen);
    cert::check(bool(f >> a >> b >> c >> d >> clock) && clock == 0, "clock");
    tasks[id] = parse(fen);
  }
  map<pair<int, string>, int> work;
  map<string, set<int>> seen, success;
  getline(log, line);
  while (getline(log, line)) {
    replace(line.begin(), line.end(), ',', ' ');
    istringstream s(line);
    int fold, cap, used, states;
    string arm;
    cert::check(bool(s >> fold >> arm >> id >> cap >> used >> states),
                "ledger");
    cert::check(fold >= 0 && fold < 5 && (arm == "learned" || arm == "offer" || arm == "augmented"),
                "arm");
    auto p = tasks.at(id);
    cert::check(p.side && legal(p).count >= 2 && seen[arm].insert(id).second,
                "task");
    auto &sum = work[{fold, arm}];
    cert::check(cap == min(100000, 2000000 - sum) && used > 0 && used <= cap &&
                    states >= 0,
                "slots");
    sum += used;
    if (!states)
      continue;
    cert::check(bool(getline(cin, line)), "missing stream");
    string prefix = to_string(fold) + "\t" + arm + "\t" + to_string(id) + "\t";
    cert::check(line.starts_with(prefix), "order");
    string codes = line.substr(prefix.size());
    replace(codes.begin(), codes.end(), ',', '\n');
    istringstream stream(codes + "\n");
    cert::Replay replay{stream};
    replay.verify(p, 0);
    cert::check(replay.states.size() == size_t(states), "position count");
    success[arm].insert(id);
  }
  cert::check(seen.size() == 2 && seen.contains("learned") && work.size() == 10 && !getline(cin, line),
              "missing fold or extra choices");
  for (auto &[arm, ids] : seen) {
    long long sum = 0;
    for (int f = 0; f < 5; f++)
      sum += work.at({f, arm});
    cout << arm << ',' << ids.size() << ',' << sum << ',' << success[arm].size()
         << '\n';
  }
  return 0;
} catch (const exception &e) {
  cerr << e.what() << '\n';
  return 1;
}
