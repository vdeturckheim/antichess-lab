// Independent bounded minimization on the square-array rules.
// No hashing, bitboards or move-order hints. Enumerate every plausible
// tree using a nonterminal lower bound when budgeting remaining siblings.
#include "../../src/fen.hpp"
#include <iostream>
#include <limits>
using namespace anti;
struct Strategy {
  int size = 0;
  uint64_t count = 0;
  std::string text;
};
std::string edge(Move m, const Strategy &child) {
  std::string uci{char('a' + m.from % 8), char('1' + m.from / 8),
                  char('a' + m.to % 8), char('1' + m.to / 8)};
  if (m.promotion)
    uci += " pnbrqk"[m.promotion];
  return "{\"move\":\"" + uci + "\",\"proof\":" + child.text + "}";
}
Strategy terminal(bool attacker) {
  return {1, 1,
          attacker ? R"({"outcome":"win","children":[]})"
                   : R"({"outcome":"loss","children":[]})"};
}
uint64_t calls;
Strategy search(const Position &p, int cap, bool attacker) {
  ++calls;
  if (cap <= 0)
    return {};
  bool enemy = false;
  for (auto c : p.squares)
    if (c && color(c) != p.side)
      enemy = true;
  if (!enemy)
    return attacker ? Strategy{} : terminal(false);
  auto l = legal(p);
  if (!l.count)
    return attacker ? terminal(true) : Strategy{};
  if (attacker) {
    Strategy best;
    for (int i = 0; i < l.count; i++) {
      auto m = l.items[i];
      auto child = search(play(p, m), cap - 1, false);
      if (!child.size)
        continue;
      if (child.size + 1 > cap)
        throw std::runtime_error("cap");
      if (!best.size || child.size + 1 < best.size) {
        cap = child.size + 1;
        best = {cap, 0,
                R"({"outcome":"win","children":[)" + edge(m, child) + "]}"};
      }
      if (UINT64_MAX - best.count < child.count)
        throw std::overflow_error("sum");
      best.count += child.count;
    }
    return best;
  }
  if (cap <= l.count)
    return {};
  Strategy result{1, 1, R"({"outcome":"loss","children":[)"};
  for (int i = 0; i < l.count; i++) {
    auto m = l.items[i];
    auto child =
        search(play(p, m), cap - result.size - (l.count - 1 - i), true);
    if (!child.size)
      return {};
    result.size += child.size;
    if (UINT64_MAX / result.count < child.count)
      throw std::overflow_error("product");
    result.count *= child.count;
    if (i)
      result.text += ",";
    result.text += edge(m, child);
  }
  result.text += "]}";
  return result;
}
int main(int argc, char **argv) {
  if (argc != 2)
    return 1;
  int cap = std::stoi(argv[1]);
  if (cap < 1 || cap > 64)
    return 1;
  std::string fen;
  std::getline(std::cin, fen);
  auto p = parse(fen);
  auto s = search(p, cap, true);
  std::cerr << "budget=" << cap << " minimum=" << s.size
            << " strategies=" << s.count << " calls=" << calls << "\n";
  if (s.size)
    std::cout << s.text << '\n';
}
