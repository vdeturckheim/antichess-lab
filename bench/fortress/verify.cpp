// Verify two-sided draw bounds. No search code, transposition hashes or
// tablebases. Index by the full legal path from the initial position.
#define main unused_replay
#include "../../tests/replay.cpp"
#undef main
#include "lemma.hpp"
#include <map>
#include <set>
void demand(bool ok) {
  if (!ok)
    throw std::runtime_error("invalid draw evidence");
}
using Map = std::map<std::string, int>;
Map evidence;
constexpr int WHITE = 1, BLACK = 2;
Position walk(std::string_view key, int *clock = nullptr) {
  auto p = parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1");
  while (!key.empty()) {
    auto l = legal(p);
    int j = 0;
    while (j < l.count && !key.starts_with(Replay::uci(l.items[j])))
      ++j;
    demand(j < l.count);
    auto m = l.items[j];
    key.remove_prefix(Replay::uci(m).size());
    if (clock)
      *clock =
          (kind(p.squares[m.from]) == Pawn || p.squares[m.to]) ? 0 : *clock + 1;
    p = play(p, m);
  }
  return p;
}
bool blocked(Position p) {
  int n = 0, b = 0, survivor = 0, files = 0;
  for (int s = 0; s < 64; ++s) {
    int x = p.squares[s];
    if (!x)
      continue;
    if (color(x)) {
      if (x != (8 | Bishop) || tone(s))
        return false;
      ++b;
      continue;
    }
    ++n;
    if (x == Bishop && tone(s))
      ++survivor;
    if (x == Pawn) {
      int f = 1 << (s % 8);
      if ((files & f) || !(f & 21) || s < 8 || s >= 56)
        return false;
      files |= f;
    }
  }
  return n <= 16 && b == 1 && survivor;
}
void escape(Position p, std::istream &in, unsigned depth = 0) {
  demand(depth < 98);
  auto l = legal(p);
  demand(l.count > 0);
  int replies = p.side ? l.count : 1;
  for (int i = 0; i < replies; ++i) {
    std::string word;
    demand(bool(in >> word));
    if (!i && word == "=") {
      demand(blocked(p));
      for (int s = 0; s < 64; ++s)
        if (p.squares[s] && !color(p.squares[s]))
          demand(p.squares[s] == Bishop && tone(s));
      return;
    }
    int j = 0;
    while (j < l.count && Replay::uci(l.items[j]) != word)
      ++j;
    demand(j < l.count);
    auto m = l.items[j];
    l.items[j] = l.items[--l.count];
    escape(play(p, m), in, depth + 1);
  }
}
// WHITE means White cannot lose. BLACK means Black cannot lose.
// A proof for a player moving now needs one move, the other needs all.
int bounds(Position p, const std::string &key, int depth) {
  if (blocked(p))
    return BLACK | evidence[key];
  if (evidence.count(key))
    return evidence.at(key);
  auto moves = legal(p);
  bool other = false;
  for (auto pc : p.squares)
    if (pc && color(pc) != p.side)
      other = true;
  int us = p.side ? BLACK : WHITE, them = us ^ 3;
  if (!other)
    return them;
  if (!moves.count)
    return us;
  if (!depth)
    return 0;
  int b = them;
  for (int i = 0; i < moves.count; ++i) {
    auto m = moves.items[i];
    auto child = play(p, m);
    int r = bounds(child, key + Replay::uci(m), depth - 1);
    b |= us & r;
    if (!(them & r))
      b &= us;
  }
  return b;
}
void report(const std::string &key) {
  int clock = 0;
  auto p = walk(key, &clock);
  std::cout << key << "\t";
  for (int rank = 7; rank >= 0; --rank) {
    int gap = 0;
    for (int f = 0; f < 8; f++) {
      int x = p.squares[rank * 8 + f];
      if (!x) {
        ++gap;
        continue;
      }
      if (gap)
        std::cout << gap;
      gap = 0;
      std::cout << " PNBRQK  pnbrqk"[x];
    }
    if (gap)
      std::cout << gap;
    if (rank)
      std::cout << "/";
  }
  std::cout << (p.side ? " b - " : " w - ");
  if (p.ep < 0)
    std::cout << "-";
  else
    std::cout << char(97 + p.ep % 8) << char(49 + p.ep / 8);
  std::cout << " " << clock << " " << (key.size() / 8 + 1) << "\n";
}
int main(int argc, char **argv) try {
  demand(argc == 2);
  establish();
  std::set<std::string> replies, parents;
  std::string k, path, extra;
  unsigned draws = 0, trees = 0;
  while (std::cin >> k >> path) {
    demand(k.size() == 169 && k[167] == '1' && !evidence.count(k));
    auto p = walk(k);
    demand(!p.side);
    std::ifstream in(std::string(argv[1]) + "/" + path);
    if (path.ends_with(".moves")) {
      demand(blocked(p));
      escape(p, in);
      evidence[k] = 3;
      ++draws;
      report(k);
      replies.insert(k.substr(0, 164));
      parents.insert(k.substr(0, 160));
    } else {
      std::string json;
      demand(bool(in >> json));
      Replay r{json};
      evidence[k] = r.check(p, 0) ? WHITE : BLACK;
      demand(r.json.empty());
      ++trees;
    }
    demand(!(in >> extra));
  }
  demand(draws && trees);
  std::cerr << "bishop draws " << draws << " verified trees " << trees << "\n";
  for (auto &keys : {replies, parents}) {
    int count = 0;
    for (const auto &key : keys)
      if (bounds(walk(key), key, key.size() == 164 ? 1 : 2) == 3) {
        ++count;
        report(key);
      }
    std::cerr << "exact draws " << count << "/" << keys.size() << "\n";
  }
} catch (const std::exception &e) {
  std::cerr << e.what() << "\n";
  return 1;
}
