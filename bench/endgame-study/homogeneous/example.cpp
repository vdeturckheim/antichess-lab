#define KINGS_LIBRARY
#include "kings.cpp"
#include <sstream>
// Does a strategy meet both a termination deadline and an initial
// first-capture budget? Later deadlines are at least 87 plies long.
std::unordered_map<U, Window> freeplay;
bool exact(U u, int left, int total) {
  int d = table[u], dtm = abs(d) - 1;
  if (!left || total < dtm)
    return false;
  if (bound(u) <= left)
    return true;
  auto &w = freeplay[(u << 8) + (total - dtm)];
  if (left <= w.low)
    return false;
  if (left >= w.high)
    return true;
  auto p = decode(u);
  auto m = legal(p);
  bool good = p.squares[m.items[0].to] != 0;
  if (!good) {
    good = d < 0;
    for (int phase = 0; phase <= (d > 0 && total > dtm); phase++) {
      for (int i = 0; i < m.count; i++) {
        U v = encode(play(p, m.items[i]));
        int r = table[v];
        if (d > 0 && (r >= 0 || -r > total || (r != 1 - d) != bool(phase)))
          continue;
        if (d < 0 && (r <= 0 || r >= -d))
          throw std::runtime_error("bad rank");
        bool ok = exact(v, left - 1, total - 1);
        if (ok == (d > 0)) {
          good = ok;
          break;
        }
      }
      if (good == (d > 0))
        break;
    }
  }
  if (good)
    w.high = std::min(w.high, left);
  else
    w.low = std::max(w.low, left);
  return good;
}

// Check every sufficient and insufficient bound using a separate
// bitboard move generator. Dependency order is remaining total, not
// unclocked rank, since intentionally slower moves are now allowed.
void replay() {
  for (auto [key, w] : freeplay) {
    U u = key >> 8;
    int d = table[u], total = abs(d) - 1 + (key & 255);
    if (w.low >= w.high)
      throw std::runtime_error("interval");
    Board b(decode(u));
    Expansion ml;
    expand(b, tables, ml);
    if (boardIndex(b) != u || !ml.count || ml.count > 64)
      throw std::runtime_error("board");
    if (bit(ml.moves[0].to) & b.side[1 - b.turn]) {
      if (w.low != 0 || w.high < 1)
        throw std::runtime_error("capture");
      continue;
    }
    int a = d > 0 ? 255 : 0, z = a, choices = 0;
    for (int j = 0; j < ml.count; j++) {
      U child = boardIndex(b.after(ml.moves[j]));
      int r = table[child];
      if (d > 0 && (r >= 0 || -r > total))
        continue;
      if (d < 0 && (r <= 0 || r >= -d))
        throw std::runtime_error("losing rank");
      ++choices;
      int lo = 1, hi = abs(r) - 1 - 2 * (n - 1);
      if ((r > 0) != (b.turn == 1))
        throw std::runtime_error("expected White win");
      auto it = freeplay.find((child << 8) + (total - abs(r)));
      if (it != freeplay.end()) {
        lo = it->second.low + 1;
        hi = std::min(hi, it->second.high);
      }
      if (lo > hi)
        throw std::runtime_error("impossible child");
      a = d > 0 ? std::min(a, 1 + lo) : std::max(a, 1 + lo);
      z = d > 0 ? std::min(z, 1 + hi) : std::max(z, 1 + hi);
    }
    if (!choices || a <= w.low || z > w.high)
      throw std::runtime_error("unverified claim");
  }
}
int main(int argc, char **argv) {
  if (argc != 3)
    throw std::runtime_error("example KKKKKvK.i16 lines.csv");
  init();
  n = 5;
  span = c[64][5];
  std::vector<int16_t> a(32 * span);
  std::ifstream raw(argv[1], std::ios::binary);
  if (!raw.read(reinterpret_cast<char *>(a.data()), 2 * a.size()))
    throw std::runtime_error("input");
  table = a.data();
  all = false;
  int count = 0;
  for (U u = 0; u < a.size(); ++u)
    if (bound(u) > 87 && !safe(u, 87)) {
      ++count;
      bool result = exact(u, 87, abs(table[u]) - 1);
      if (!result)
        throw std::runtime_error("87 failed");
    }
  if (count != 16)
    throw std::runtime_error("count");
  audit();
  std::cerr << "87-ply exceptions verified=" << 4 * count << "\n";
  std::ifstream in(argv[2]);
  std::string row;
  std::vector<std::vector<std::string>> whole;
  while (std::getline(in, row)) {
    std::istringstream input(row);
    std::string col;
    std::vector<std::string> r;
    while (std::getline(input, col, ','))
      r.push_back(col);
    if (r[0] == "KKKKKvK" && r[1] == "all" && !parse(r[2]).side)
      whole.push_back(r);
  }
  std::reverse(whole.begin(), whole.end());
  int tied = 0;
  std::cout << "fen,first_budget,move,dtm,can_follow_local_dtm,clocked_dtm\n";
  for (auto &r : whole) {
    int d = std::stoi(r[4]), budget = std::stoi(r[3]) - 1;
    auto p = parse(r[2]);
    U u = encode(p);
    all = false;
    if (!safe(u, budget))
      continue;
    std::cerr << "fork " << r[2] << " first budget " << budget << " D=" << d
              << std::endl;
    auto moves = legal(p);
    for (int i = 0; i < moves.count; i++) {
      auto m = moves.items[i];
      U v = encode(play(p, m));
      if (-table[v] != d)
        continue;
      auto sq = [](int s) {
        return std::string{char('a' + s % 8), char('1' + s / 8)};
      };
      int distance = 0;
      for (int limit = d; limit <= d + 8; limit += 2)
        if (exact(v, budget - 1, limit - 1)) {
          distance = limit;
          break;
        }
      if (!distance)
        throw std::runtime_error("distance bound");
      ++tied;
      std::string f = r[2].substr(0, r[2].find(' '));
      std::cout << f << " w - - " << 100 - budget << " "
                << 1 + (95 - budget) / 2 << "," << budget << "," << sq(m.from)
                << sq(m.to) << "," << d << "," << safe(v, budget - 1) << ","
                << distance << "\n";
    }
    break;
  }
  if (tied != 5)
    throw std::runtime_error("fork");
  audit();
  replay();
  std::cerr << "deadline windows verified=" << freeplay.size() << "\n";
}
