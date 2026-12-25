// Over all unclocked wins with DTM > 100, retain all and only those
// unable to force a favorable capture in 100 plies. Test longer deadlines.
#define PRESERVE_LIBRARY
#include "preserve.cpp"
std::vector<uint8_t> failed(size5);
bool direct(int i, int left, bool ref) {
  int d = raw[i];
  if (abs(d) - 1 <= left || left >= budget[i])
    return true;
  if (left <= failed[i])
    return false;
  ++expanded;
  Five f = layout;
  Board b{};
  if (!f.decode(i, b))
    throw std::runtime_error("decode");
  MoveBuffer<108> ml;
  if (ref) {
    Position p{};
    p.side = b.turn;
    for (int j = 0; j < 5; ++j)
      p.squares[f.sq[j]] = f.men[j];
    auto moves = legal(p);
    if (moves.count > 108)
      throw std::runtime_error("moves");
    ml.count = moves.count;
    for (int j = 0; j < ml.count; ++j)
      ml.moves[j] = moves.items[j];
  } else
    expand(b, tables, ml);
  if (ml.count <= 0 || ml.count > 108)
    throw std::runtime_error("move count");
  auto save = [&](bool ok) {
    if (ok)
      budget[i] = std::min(int(budget[i]), left);
    else
      failed[i] = std::max(int(failed[i]), left);
    if (failed[i] >= budget[i])
      throw std::runtime_error("monotonicity");
    return ok;
  };
  if (b.side[1 - b.turn] & bit(ml.moves[0].to))
    return save(true);
  for (int j = 0; j < ml.count; ++j) {
    auto move = ml.moves[j];
    int child = ref ? refChild(f, move, b.turn) : f.child(move, b.turn);
    if (d > 0 && raw[child] >= 0)
      continue;
    if (d < 0 && raw[child] <= 0)
      throw std::runtime_error("escape");
    bool result = direct(child, left - 1, ref);
    if (result == (d > 0))
      return save(result);
  }
  return save(d < 0);
}
int main(int argc, char **argv) {
  if (argc != 3)
    throw std::runtime_error("usage: horizon MATERIAL FILE");
  layout = material(argv[1]);
  init();
  if (layout.count != 5 ||
      std::count(layout.men, layout.men + 5, layout.men[0]) != 1)
    throw std::runtime_error("need singleton");
  std::ifstream f(argv[2], std::ios::binary);
  if (!f.read(reinterpret_cast<char *>(raw.data()), 2 * size5) ||
      f.peek() != EOF)
    throw std::runtime_error("bad input");
  std::vector<int> roots;
  for (int i = 0; i < size5; i++) {
    int d = abs(raw[i]) - 1;
    if (d <= 100)
      continue;
    Five m = layout;
    Board b{};
    if (!m.decode(i, b))
      throw std::runtime_error("invalid input");
    if (std::popcount(b.side[0] | b.side[1]) != 5)
      continue;
    roots.push_back(i);
  }
  std::cerr << roots.size() << " roots\n";
  std::vector<int> prior;
  for (bool ref : {false, true}) {
    expanded = 0;
    std::fill(budget.begin(), budget.end(), 255);
    std::fill(failed.begin(), failed.end(), 0);
    auto pending = roots;
    for (int t = 100; t < 255; t++) {
      int hist[2] = {}, sample = -1;
      size_t n = 0;
      for (int i : pending)
        if (!direct(i, t, ref)) {
          Five m = layout;
          Board b{};
          m.decode(i, b);
          if ((raw[i] > 0) != (b.turn == 0))
            throw std::runtime_error("unexpected Black");
          hist[b.turn] += m.sq[0] % 8 == m.sq[0] / 8 ? 4 : 8;
          if (sample < 0)
            sample = i;
          pending[n++] = i;
        }
      pending.resize(n);
      if (t == 100 && pending.empty())
        throw std::runtime_error("no failures");
      if (!ref) {
        prior.insert(prior.end(), pending.begin(), pending.end());
        prior.push_back(-1);
        std::cout << argv[1] << "," << t << "," << hist[0] << "," << hist[1]
                  << "," << (sample < 0 ? "" : fen(layout, sample))
                  << std::endl;
      } else {
        if (prior.size() < n + 1 ||
            !std::equal(pending.begin(), pending.end(), prior.begin()) ||
            prior[n] != -1)
          throw std::runtime_error("mismatch");
        prior.erase(prior.begin(), prior.begin() + n + 1);
      }
      if (!n)
        break;
    }
    std::cerr << "visited " << expanded << "\n";
  }
  if (!prior.empty())
    throw std::runtime_error("leftover");
}
