// Quotient the proven drawing graph by the eight board symmetries.
#include "../../../src/fen.hpp"
#include <algorithm>
#include <iostream>
#include <map>
#include <set>
#include <vector>
using namespace std;
using namespace anti;
int main() try {
  vector<Position> positions(1);
  string line;
  while (getline(cin, line) && line != "row,move,next_row")
    positions.push_back(parse(line));
  if (positions.size() != 81)
    throw runtime_error("state count");
  map<string, int> groups;
  vector<int> id(81), edge(81);
  vector<string> move(81);
  for (int i = 1; i <= 80; i++) {
    set<string> orbit;
    auto &p = positions[i];
    for (int t = 0; t < 8; t++) {
      string image(65, 0);
      image[64] = p.side;
      for (int j = 0; j < 64; j++) {
        int a = t & 1 ? j % 8 * 8 + j / 8 : j;
        image[a ^ (t & 2 ? 7 : 0) ^ (t & 4 ? 56 : 0)] = p.squares[j];
      }
      orbit.insert(image);
    }
    if (orbit.size() != 8)
      throw runtime_error("stabilizer");
    id[i] = groups.emplace(*orbit.begin(), i).first->second;
  }
  map<int, int> quotient;
  while (getline(cin, line)) {
    replace(line.begin(), line.end(), ',', ' ');
    istringstream in(line);
    int a, b;
    string m;
    if (!(in >> a >> m >> b) || a < 1 || a > 80 || b < 1 || b > 80 || edge[a])
      throw runtime_error("edge");
    edge[a] = b;
    move[a] = m;
    if (quotient.emplace(id[a], id[b]).first->second != id[b])
      throw runtime_error("asymmetric");
  }
  if (groups.size() != 10)
    throw runtime_error("orbit count");
  cout << "row,orbit,move,next,orbit_next,tail,period\n";
  for (int i = 1; i <= 80; i++) {
    map<int, int> seen;
    int j = i, d = 0;
    while (!seen.count(j)) {
      if (!j)
        throw runtime_error("missing edge");
      seen[j] = d++;
      j = edge[j];
    }
    cout << i << ',' << id[i] << ',' << move[i] << ',' << edge[i] << ','
         << id[edge[i]] << ',' << seen[j] << ',' << d - seen[j] << '\n';
  }
} catch (exception &e) {
  cerr << e.what() << '\n';
  return 1;
}
