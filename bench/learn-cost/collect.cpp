// Export first-pass observations only. Later proofs in wins/ are ineligible.
#define CERT_LIBRARY
#include "../hard-search/check-dag.cpp"
#include <sstream>
using namespace anti;
using namespace std;
int main(int argc, char **argv) try {
  if (argc != 3)
    throw runtime_error("collect pass-directory wins-directory < tasks");
  string id, fen;
  while (cin >> id && getline(cin, fen)) {
    auto p = parse(fen);
    if (!p.side)
      continue;
    string a, b, c, d;
    int quiet;
    istringstream f(fen);
    cert::check(bool(f >> a >> b >> c >> d >> quiet) && !quiet,
                "need fresh clocks");
    string base = string(argv[1]) + "/" + id;
    ifstream log(base + ".csv");
    string line;
    cert::check(bool(getline(log, line)), "search log");
    replace(line.begin(), line.end(), ',', ' ');
    istringstream l(line);
    string status;
    long long checked, expansions, slots;
    cert::check(bool(l >> status >> checked >> expansions >> slots) &&
                    slots > 0,
                "bad search log");
    size_t positions = 0;
    ifstream receipt(base + ".ok");
    string token;
    if (receipt >> token) {
      ifstream file(string(argv[2]) + "/" + id + ".dag");
      cert::Replay r{file};
      auto z = r.verify(p, quiet);
      ostringstream wanted;
      wanted << "win," << z.size << ',' << r.states.size() << ',' << r.choices
             << ',' << z.height << ',' << r.maxQuiet;
      cert::check(token == wanted.str(), "proof mismatch");
      positions = r.states.size();
    }
    cout << id << ',' << slots << ',' << positions << '\n';
  }
  return 0;
} catch (const exception &e) {
  cerr << e.what() << '\n';
  return 1;
}
