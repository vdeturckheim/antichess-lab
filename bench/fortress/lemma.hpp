#include <bit>
#include <iostream>
using Mask = unsigned long long;
Mask adj[64][3];
bool stacked;
int piece[64], enemySquare;
Mask bit(int s) { return 1ull << s; }
int tone(int s) { return (s ^ (s / 8)) & 1; }
size_t visits = 0;
bool dfs(Mask used, Mask todo, Mask pawns, int count, int black) {
  visits++;
  todo &= ~used;
  if (!todo) {
    enemySquare = black;
    return true;
  }
  if (std::popcount(todo) > count || (black >= 0 && (todo & bit(black))))
    return false;
  int s = std::countr_zero(todo);
  used |= bit(s);
  for (int i = 0; i < 3; ++i) {
    piece[s] = i + 1;
    if (dfs(used, todo | adj[s][i], pawns, count - 1, black))
      return true;
  }
  piece[s] = 4;
  if (s >= 8 && s < 56 && (pawns & bit(s % 8))) {
    Mask left = stacked ? pawns : pawns ^ bit(s % 8);
    if (dfs(used, todo | bit(s + 8), left, count - 1, black))
      return true;
    if (black < 0 && !tone(s + 8) && !((todo | used) & bit(s + 8)) &&
        dfs(used, todo, left, count - 1, s + 8))
      return true;
  }
  piece[s] = 0;
  return false;
}
void prepare() {
  for (int i = 0; i < 64; ++i)
    for (int j = 0; j < 64; ++j) {
      int a = abs(i % 8 - j % 8), b = abs(i / 8 - j / 8);
      if (a == 1 && b == 1)
        adj[i][0] |= bit(j);
      if (a + b == 1)
        adj[i][1] |= bit(j);
      if (a * b == 2)
        adj[i][2] |= bit(j);
    }
}
bool candidate(int files, int n) {
  for (int s = 0; s < 64; ++s)
    if (tone(s)) {
      piece[s] = 1;
      if (dfs(bit(s), adj[s][0], files, n - 1, -1))
        return true;
      piece[s] = 0;
    }
  return false;
}
void establish() {
  prepare();
  if (candidate(21, 16))
    throw std::runtime_error("possible stalemate");
  std::cerr << "excluded 16 " << visits << "\n";
}
