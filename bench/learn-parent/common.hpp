#define CERT_LIBRARY
#include "../hard-search/check-dag.cpp"
#include <map>
#include <set>
#include <sstream>
using namespace anti;
using namespace std;
string material(const Position &p) {
  string k;
  for (auto c : p.squares)
    if (c)
      k += char(c);
  sort(k.begin(), k.end());
  return k;
}
bool eligible(Position p) {
  if (p.side || p.ep >= 0)
    return false;
  auto m = legal(p);
  if (m.count < 2)
    return false;
  for (int j = 0; j < m.count; j++)
    if (material(play(p, m.items[j])) != material(p))
      return false;
  return true;
}
void replay(Position p, Move m, const string &codes) {
  istringstream stream(codes);
  cert::Replay verify{stream};
  verify.verify(play(p, m), cert::zero(p, m) ? 0 : 1);
  cert::check(!verify.states.contains(cert::identity(p)), "ancestor");
  for (auto q : verify.ep) {
    q.ep = -1;
    cert::check(cert::identity(q) != cert::identity(p), "ep ancestor");
  }
}
