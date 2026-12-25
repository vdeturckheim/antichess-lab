// Independent check of both the lower bounds and the witness FENs.
#include "../../../src/fen.hpp"
#include "../lemma.hpp"
#include <algorithm>
#include <array>
#include <fstream>
using namespace anti;

void require(bool ok) {
  if (!ok)
    throw std::runtime_error("invalid inventory result");
}

// Slots for dark bishop, light bishop, rook, knight, king or queen,
// and the eight shared pawn origins. In a stalemate a nonroyal king
// and a queen have identical blocker requirements.
using Stock = std::array<int, 6>;
constexpr Stock start{1, 1, 2, 2, 2, 8};

bool possible(Mask occupied, Mask needs, Mask files, int left, Mask enemy,
              Stock st) {
  needs &= ~occupied;
  if (!needs)
    return true;
  if ((needs & enemy) || std::popcount(needs) > left)
    return false;
  int i = std::countr_zero(needs);
  occupied |= bit(i);
  for (int kind : {tone(i), 2, 3, 4}) {
    auto stock = st;
    if (--stock[stock[kind] ? kind : 5] < 0)
      continue;
    auto rays = adj[i];
    Mask add = kind == 4 ? rays[0] | rays[1] : rays[std::max(0, kind - 1)];
    if (possible(occupied, needs | add, files, left - 1, enemy, stock))
      return true;
  }
  if (i < 8 || i >= 56 || !st[5] || !(files & bit(i % 8)))
    return false;
  --st[5];
  if (!stacked)
    files ^= bit(i % 8);
  Mask front = bit(i + 8);
  if (possible(occupied, needs | front, files, left - 1, enemy, st))
    return true;
  // A Black bishop may block the pawn. Relax attacks on that bishop
  // for impossibility tests. Actual witnesses use legal() below.
  return !enemy && !tone(i + 8) && !(front & (needs | occupied)) &&
         possible(occupied, needs, files, left - 1, front, st);
}

void exclude(int files, int limit) {
  Stock st = start;
  --st[1];
  for (int i = 0; i < 64; ++i)
    if (tone(i))
      require(!possible(bit(i), adj[i][0], files, limit - 1, 0, st));
}

void witness(int files, int n, const std::string &fen) {
  auto p = parse(fen);
  require(!p.side && p.ep == -1 && !legal(p).count);
  int total = 0, enemies = 0;
  std::array<int, 8> qty{};
  for (int i = 0; i < 64; ++i) {
    auto x = p.squares[i];
    if (!x)
      continue;
    if (color(x)) {
      require(!tone(i) && kind(x) == Bishop);
      ++enemies;
      continue;
    }
    if (x == Pawn) {
      require((files & bit(i % 8)) && i >= 8 && i < 56);
      if (!stacked)
        files ^= bit(i % 8);
    }
    ++qty[x == Bishop && tone(i) ? 7 : x];
    ++total;
  }
  require(enemies == 1 && total == n && qty[7]);
  int used = qty[Pawn];
  for (int i = Knight; i <= 7; i++)
    used += std::max(0, qty[i] - (i == Knight || i == Rook ? 2 : 1));
  require(used <= 8);
}

int main(int argc, char **argv) {
  require(argc == 2 || (argc == 3 && std::string(argv[2]) == "stacked"));
  stacked = argc == 3;
  prepare();
  std::ifstream in(argv[1]);
  std::string line;
  require(bool(std::getline(in, line)) &&
          line == "allowed_files,min_white,stalemate_fen");
  std::array<int, 256> mins{};
  int present = 0, tests = 0;
  for (int mask = 0; mask < 256; ++mask) {
    std::string files, n, fen;
    require(bool(std::getline(in, line)));
    std::istringstream fields(line);
    std::getline(fields, files, ',');
    std::getline(fields, n, ',');
    std::getline(fields, fen);
    std::string name;
    for (int i = 0; i < 8; ++i)
      if (mask & bit(i))
        name += char('a' + i);
    require(files == (mask ? name : "-"));
    int target = mask & (bit(1) | bit(6)) ? 2
                 : (mask & 160) == 160    ? 4
                 : (mask & 13) == 13      ? 8
                 : (mask & 53) == 53      ? (stacked ? 12 : 13)
                                          : 17;
    require(n == (target == 17 ? ">16" : std::to_string(target)));
    mins[mask] = target;
    if (target == 17)
      require(fen == "-");
    else {
      witness(mask, target, fen);
      ++present;
    }
  }
  require(!std::getline(in, line));
  // A stronger or equal lower bound on a superset covers this mask.
  for (int i = 0; i < 256; ++i) {
    bool covered = false;
    for (int j = i + 1; j < 256; ++j)
      if ((i & j) == i && mins[j] >= mins[i])
        covered = true;
    if (!covered) {
      exclude(i, mins[i] - 1);
      ++tests;
    }
  }
  std::cout << "stacked=" << stacked << " masks=256 witnesses=" << present
            << " maximal_exclusions=" << tests << "\n";
}
