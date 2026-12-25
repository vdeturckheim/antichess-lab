// Reconstruct unclocked NKKvRK White wins from four-man tables.
// Vary only the first capture deadline. Subsequent clocks are disabled.
#define ROOK_LIBRARY
#include "rook.cpp"
namespace rook {
Row w(size), b(size);
Byte late(size);
void iterate(int example) {
  Row nw(size), nb(size), flags(size);
  std::cout << "deadline,white_added,black_added,white_faster,black_faster,"
               "example_dtm\n";
  U white = 0, black = 0;
  for (int d = 1; d <= 180; d++) {
    U wa = 0, ba = 0, we = 0, be = 0;
    int errors = 0;
#pragma omp parallel for schedule(dynamic, 8192)                               \
    reduction(+ : wa, ba, we, be, errors)
    for (int u = 0; u < size; u++) {
      if (d > 1 && !flags[u])
        continue;
      State x(u);
      if (d == 1) {
        if (!x.valid())
          continue;
        flags[u] = 1 + 2 * x.whiteMust() + 4 * x.blackMust();
      }
      int a = flags[u] & 2 ? (d == 1 ? x.takeWhite() : w[u])
                           : (d == 1 ? 0 : x.white(u, b));
      int z = flags[u] & 4 ? (d == 1 ? x.takeBlack() : b[u])
                           : (d == 1 ? 0 : x.black(u, w));
      if ((w[u] && (!a || a > w[u])) || (b[u] && (!z || z > b[u])))
        ++errors;
      if (a != w[u])
        (w[u] ? we : wa) += x.weight();
      if (z != b[u])
        (b[u] ? be : ba) += x.weight();
      if (d == 112 && a && !w[u])
        late[u] = 1;
      nw[u] = a;
      nb[u] = z;
    }
    if (errors)
      throw std::runtime_error("monotonicity");
    white += wa;
    black += ba;
    w.swap(nw);
    b.swap(nb);
    std::cout << d << "," << wa << "," << ba << "," << we << "," << be << ","
              << w[example] << std::endl;
    if (!(wa + ba + we + be)) {
      if (white != 275483964 || black != 145681152)
        throw std::runtime_error("unexpected wins");
      return;
    }
  }
  throw std::runtime_error("no convergence");
}
struct Pair {
  uint8_t some, all;
};
std::vector<Pair> bounds[2];
int key(const anti::Position &p) {
  int a = -1, b = -1, r = -1, n = -1, k = -1;
  for (int i = 0; i < 64; ++i) {
    switch (p.squares[i]) {
    case anti::King:
      (a < 0 ? a : b) = i;
      break;
    case 8 + anti::King:
      k = i;
      break;
    case 8 + anti::Rook:
      n = i;
      break;
    case anti::Knight:
      r = i;
      break;
    }
  }
  return State::code(r, n, k, a, b);
}
Pair policy(int u, int side) {
  auto &ans = bounds[side][u];
  if (ans.some)
    return ans;
  int d = (side ? b : w)[u];
  auto p = board(u, side);
  auto moves = anti::legal(p);
  if (p.squares[moves.items[0].to])
    return ans = Pair{1, 1};
  int some = side ? 0 : 999, all = 0;
  for (int i = 0; i < moves.count; i++) {
    int child = key(anti::play(p, moves.items[i]));
    int v = (side ? w : b)[child];
    if (!side && v != d - 1)
      continue;
    if (!v || v >= d)
      throw std::runtime_error("nondecreasing rank");
    auto pair = policy(child, 1 - side);
    some = side ? std::max(some, pair.some + 1) : std::min(some, pair.some + 1);
    all = std::max(all, pair.all + 1);
  }
  if (!some || some > all || all > d)
    throw std::runtime_error("policy");
  return ans = Pair{uint8_t(some), uint8_t(all)};
}
void check(int root, const std::string &path) {
  U must[2][19]{}, tie[2][19]{};
  for (auto &v : bounds)
    v.resize(size);
  auto p = policy(root, 0);
  std::cerr << "root dtm=" << w[root] << " some=" << int(p.some)
            << " all=" << int(p.all) << "\n";
  if (p.some != 152 || p.all != 162)
    throw std::runtime_error("root threshold");
  int some = 0, all = 0;
  U countSome = 0, countAll = 0;
  for (int side : {0, 1})
    for (int u = 0; u < size; u++)
      if ((side ? b : w)[u] > 144) {
        auto x = policy(u, side);
        if ((!side && late[u]) != (x.some == 152) ||
            (x.some == 152) != (x.all == 162))
          throw std::runtime_error("different extremal sets");
        for (int L = 144; L <= 162; L++) {
          if (x.some > L)
            must[side][L - 144] += State(u).weight();
          else if (x.all > L)
            tie[side][L - 144] += State(u).weight();
        }
        if (x.some > some) {
          some = x.some;
          countSome = 0;
        }
        if (x.some == some)
          countSome += State(u).weight();
        if (x.all > all) {
          all = x.all;
          countAll = 0;
        }
        if (x.all == all)
          countAll += State(u).weight();
      }
  std::ofstream csv;
  csv.exceptions(std::ios::badbit | std::ios::failbit);
  csv.open(path);
  csv << "deadline,white_to_move_must_deviate,white_to_move_tie_sensitive,"
         "black_to_move_must_deviate,black_to_move_tie_sensitive\n";
  for (int t = 0; t < 19; t++)
    csv << 144 + t << "," << must[0][t] << "," << tie[0][t] << "," << must[1][t]
        << "," << tie[1][t] << "\n";
  if (some != p.some || all != p.all)
    throw std::runtime_error("threshold");
  std::cerr << "at some=" << countSome << " at all=" << countAll << "\n";
}
void line(int root, const std::string &file) {
  std::ofstream out;
  out.exceptions(std::ios::badbit | std::ios::failbit);
  out.open(file);
  out << "example,fen,plies_until_capture,legal_moves,optimal_moves,move,"
         "capture,dtm,some,all\n";
  for (bool worst : {false, true}) {
    auto p = board(root, 0);
    auto get = [&](Pair q) { return worst ? q.all : q.some; };
    int d = get(policy(root, 0));
    for (; d > 0; --d) {
      int u = key(p), dtm = (p.side ? b : w)[u];
      auto x = policy(u, p.side);
      if (get(x) != d)
        throw std::runtime_error("nondecreasing policy");
      auto ml = anti::legal(p);
      int chosen = -1, count = 0;
      for (int j = 0; j < ml.count; j++) {
        auto m = ml.items[j];
        if (bool(p.squares[m.to]) != (d == 1))
          throw std::runtime_error("capture timing");
        if (d > 1) {
          int v = key(anti::play(p, m));
          if (!p.side && b[v] != dtm - 1)
            continue;
          if (get(policy(v, 1 - p.side)) != d - 1)
            continue;
        }
        if (chosen < 0)
          chosen = j;
        ++count;
      }
      if (chosen < 0)
        throw std::runtime_error("no policy move");
      auto m = ml.items[chosen];
      auto sq = [](int s) {
        return std::string{char('a' + s % 8), char('1' + s / 8)};
      };
      out << 1 + int(worst) << "," << fen(p, 0, 0) << "," << d << ","
          << ml.count << "," << count << "," << sq(m.from) << sq(m.to) << ","
          << (d == 1) << "," << dtm << "," << int(x.some) << "," << int(x.all)
          << "\n";
      p = anti::play(p, m);
    }
  }
}
} // namespace rook
int main(int argc, char **argv) {
  if (argc != 4)
    throw std::runtime_error("usage: envelope TABLE_DIR LINE.csv POLICIES.csv");
  rook::swapSides = true;
  rook::resetClock = false;
  rook::init(argv[1]);
  auto root = rook::key(anti::parse("7K/6K1/8/8/8/8/8/rk1N4 w - - 0 1"));
  rook::iterate(root);
  rook::check(root, argv[3]);
  rook::line(root, argv[2]);
}
