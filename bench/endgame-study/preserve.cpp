// Find the global deadline above the already proven floor of 144 plies.
// All checks every locally fastest policy. Some checks for existence of
// one. Exact allows deviation while preserving the root's total DTM.
// All modes quantify over every reply by the defender. At the first
// capture the four-piece result and every locally fastest policy there
// are already protected by a fresh deadline of 144.
#include "../five/five.cu"
#include <bit>
constexpr int size5 = 22 * 65 * 65 * 65 * 65;
std::vector<Rank> raw(size5);
// Minimum remaining budget previously proved sufficient.
std::vector<uint8_t> budget(size5, 255);
Five layout;
long long expanded = 0;
enum Mode { All, Some, Exact } mode;
// Remaining DTM slack compared with unclocked rank belongs in the key.
// A sufficient remaining budget stays sufficient for every longer clock.
// Collisions merely evict previous entries. No truncated keys.
struct Entry {
  uint64_t key = 0;
  uint8_t low = 0, high = 255;
};
constexpr size_t cacheSize = 1 << 23;
std::vector<Entry> cache(cacheSize);
bool prove(int id, int left, bool reference, int total) {
  int d = raw[id];
  if (!d)
    throw std::runtime_error("draw");
  int dtm = abs(d) - 1;
  if (total < dtm || !left)
    return false;
  if (dtm <= left)
    return true;
  if (mode != Exact && budget[id] <= left)
    return true;
  uint64_t key = 1 + id * 512ULL + (mode == Exact ? 256 + total - dtm : 0);
  auto &entry = cache[(key * 0x9e3779b97f4a7c15ULL) >> (64 - 23)];
  if (entry.key == key) {
    if (left >= entry.high)
      return true;
    if (left <= entry.low)
      return false;
  }
  auto save = [&](bool result) {
    if (entry.key != key)
      entry = Entry{key};
    if (result)
      entry.high = std::min(int(entry.high), left);
    else
      entry.low = std::max(int(entry.low), left);
    if (mode != Exact && result)
      budget[id] = left;
    return result;
  };
  Five f = layout;
  Board b{};
  if (!f.decode(id, b))
    throw std::runtime_error("invalid ID");
  ++expanded;
  MoveBuffer<108> ml;
  if (reference) {
    Position p{};
    p.side = b.turn;
    for (int j = 0; j < 5; j++)
      p.squares[f.sq[j]] = f.men[j];
    auto v = legal(p);
    ml.count = v.count;
    if (v.count > 108)
      throw std::runtime_error("overflow");
    for (int j = 0; j < v.count; j++)
      ml.moves[j] = v.items[j];
  } else
    expand(b, tables, ml);
  if (ml.count <= 0 || ml.count > 108)
    throw std::runtime_error("bad move count");
  if (!(b.side[1 - b.turn] & bit(ml.moves[0].to))) {
    int optimal = 0;
    const bool extra = d > 0 && mode == Exact && dtm < total;
    for (int second = 0; second <= int(extra); ++second)
      for (int j = 0; j < ml.count; j++) {
        int child = reference ? refChild(f, ml.moves[j], b.turn)
                              : f.child(ml.moves[j], b.turn);
        int v = raw[child];
        if (d > 0 && (v >= 0 || -v > total || int(v != 1 - d) != second))
          continue;
        if (d < 0 && (v <= 0 || v >= -d))
          throw std::runtime_error("bad loss");
        ++optimal;
        if (mode != All && d > 0) {
          if (prove(child, left - 1, reference, total - 1)) {
            return save(true);
          }
        } else if (!prove(child, left - 1, reference, total - 1))
          return save(false);
      }
    if (!optimal)
      throw std::runtime_error("no continuation");
    if (mode != All && d > 0)
      return save(false);
  }
  return save(true);
}
#ifndef PRESERVE_LIBRARY
int main(int argc, char **argv) try {
  if (argc != 3)
    throw std::runtime_error("usage: preserve MATERIAL TABLE.i16");
  layout = material(argv[1]);
  init();
  if (layout.count != 5)
    throw std::runtime_error("expected five men");
  std::ifstream f(argv[2], std::ios::binary);
  if (!f.read(reinterpret_cast<char *>(raw.data()), 2 * size5) ||
      f.peek() != EOF)
    throw std::runtime_error("bad input");
  std::vector<int> roots;
  int peak = 0;
  for (int i = 0; i < size5; i++) {
    int d = abs(raw[i]) - 1;
    if (d >= 255)
      throw std::runtime_error("rank too large for cache");
    if (d <= 144)
      continue;
    Five m = layout;
    Board b{};
    if (!m.decode(i, b))
      throw std::runtime_error("invalid input");
    if (std::popcount(b.side[0] | b.side[1]) != 5)
      continue;
    peak = std::max(peak, d);
    roots.push_back(i);
  }
  std::cout << argv[1] << "," << peak << "," << roots.size();
  int previous = 0;
  for (auto m : {All, Some, Exact}) {
    if (m == Exact && previous == 144) {
      std::cout << ",144,,0,0";
      continue;
    }
    mode = m;
    int answer = -1;
    for (bool ref : {false, true}) {
      std::fill(budget.begin(), budget.end(), 255);
      std::fill(cache.begin(), cache.end(), Entry{});
      expanded = 0;
      int need = 144, witness = -1;
      for (int i : roots)
        while (!prove(i, need, ref, abs(raw[i]) - 1)) {
          witness = i;
          ++need;
          if (need > peak)
            throw std::runtime_error("threshold overflow");
        }
      if (answer > 0 && answer != need)
        throw std::runtime_error("disagree");
      if (!ref)
        std::cout << "," << need << ","
                  << (witness == -1 ? "" : fen(layout, witness));
      answer = previous = need;
      std::cout << "," << expanded;
    }
  }
  std::cout << "\n";
} catch (const std::exception &e) {
  std::cerr << e.what() << "\n";
  return 1;
}
#endif
