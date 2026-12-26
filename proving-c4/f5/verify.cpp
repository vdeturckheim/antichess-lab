#define CERT_LIBRARY
#include "white.cpp"
#include <set>
using namespace std;
using namespace anti;
int main(int argc, char **argv) try {
  if (argc != 2)
    throw runtime_error("pass directory");
  string start = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1";
  auto p = parse(start);
  int clock = 0;
  auto step = [&](string code) {
    auto ms = legal(p);
    for (int j = 0; j < ms.count; j++) {
      auto m = ms.items[j];
      if (cert::code(m) != code)
        continue;
      clock = cert::zero(p, m) ? 0 : clock + 1;
      p = play(p, m);
      return;
    }
    throw runtime_error("illegal prefix: " + code);
  };
  istringstream path(
      "c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5d2 e1d2 g8e7 c2c7 b8d7 "
      "c7a7 a8a7 b2b4 a7a2 a1a2 c8a6 b5a6 f7f5 a6a7");
  string s;
  while (path >> s)
    step(s);
  set<string> used;
  auto scan = [&](string prefix) {
    auto moves = legal(p);
    int cnt = 0;
    for (int i = 0; i < moves.count; i++) {
      auto m = moves.items[i];
      string u = cert::code(m);
      string k = prefix + u;
      ifstream in(string(argv[1]) + "/" + k + ".dag");
      if (!in) {
        cout << k << ",unknown\n";
        continue;
      }
      auto q = play(p, m);
      cert::Replay check{in};
      auto v = check.verify(q, cert::zero(p, m) ? 0 : clock + 1);
      cout << k << ",white," << v.size << "," << check.states.size() << ","
           << check.choices << "," << v.height << "," << check.maxQuiet << "\n";
      used.insert(k);
      cnt++;
    }
    cerr << prefix << " " << cnt << "/" << moves.count << "\n";
  };
  scan("");
  auto after = p;
  int q = clock;
  for (string move : {"f5f4", "e8d8"}) {
    if (used.contains(move))
      continue;
    p = after;
    clock = q;
    step(move);
    step("a7a8k");
    scan(move + "a7a8k");
  }
  return 0;
} catch (const exception &e) {
  cerr << e.what() << "\n";
  return 1;
}
