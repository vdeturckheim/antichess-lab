// Standalone count of n white bishops against one black bishop on an 8x8 board.
// Each bit in a table row represents a possible location of the black bishop.
#include <array>
#include <bit>
#include <cstdint>
#include <cstdlib>
#include <iostream>
#include <limits>
#include <stdexcept>
#include <string>
#include <vector>

using Mask = std::uint32_t;
using Count = std::uint64_t;
constexpr int maxN = 12;
Count choose[65][maxN + 1];
Mask empty_rays[32];

Mask bit(int i) { return Mask{1} << i; }
int index_of(int file, int rank) { return 4 * rank + file / 2; }
Mask quiet(int s, Mask white) {
  int r = s / 4, f = 2 * (s % 4) + (r & 1);
  Mask result = 0;
  for (int dx : {-1, 1})
    for (int dy : {-1, 1})
      for (int x = f + dx, y = r + dy; x >= 0 && x < 8 && y >= 0 && y < 8;
           x += dx, y += dy) {
        Mask dest = bit(index_of(x, y));
        if (white & dest)
          break;
        result |= dest;
      }
  return result;
}
void init() {
  for (int i = 0; i <= 64; i++) {
    choose[i][0] = 1;
    for (int k = 1; k <= maxN && k <= i; k++)
      choose[i][k] = choose[i - 1][k - 1] + choose[i - 1][k];
  }
  for (int i = 0; i < 32; i++)
    empty_rays[i] = quiet(i, 0);
  // Confirm the common target lemma for each distinct nonattacking pair.
  for (int i = 0; i < 32; i++)
    for (int j = 0; j < 32; j++)
      if (i != j && !(empty_rays[i] & bit(j)) &&
          !(empty_rays[i] & empty_rays[j]))
        throw std::logic_error("no common square");
}
struct Layer {
  Count total = 0, clears[2] = {};
};
std::array<Layer, maxN + 1> layers;
// Enumerate the subsets of size k in increasing integer order.
Count next_subset(Count w) {
  Count low = w & -w, inc = w + low;
  return inc | (((inc ^ w) >> 2) / low);
}
std::vector<Mask> step(int k, const std::vector<Mask> &prev) {
  auto &layer = layers[k];
  std::vector<Mask> memo(k == maxN ? 0 : choose[32][k]);
  std::size_t row = 0;
  for (Count bits = (Count{1} << k) - 1; bits < (Count{1} << 32);
       bits = next_subset(bits)) {
    Mask w = Mask(bits);
    int pos[maxN];
    Mask remaining = w;
    for (int j = 0; j < k; j++) {
      pos[j] = std::countr_zero(remaining);
      remaining &= remaining - 1;
    }
    // Index W minus its first element. Removing position j instead of j-1
    // replaces just the j-th digit in this combinatorial number system.
    Count idx = 0;
    for (int j = 1; j < k; j++)
      idx += choose[pos[j]][j];
    Mask attacked = 0, bad = 0, offers = 0;
    for (int j = 0; j < k; j++) {
      int s = pos[j];
      if (j)
        idx = idx - choose[s][j] + choose[pos[j - 1]][j];
      Mask reachable = quiet(s, w);
      Mask good_after = prev[idx];
      attacked |= reachable;
      if (!(good_after & bit(s)))
        bad |= reachable;
      offers |= reachable & good_after;
    }
    Mask clear = ~(w | attacked), can_offer = 0;
    while (offers && (clear & ~can_offer)) {
      can_offer |= empty_rays[std::countr_zero(offers)];
      offers &= offers - 1;
    }
    Mask success_w = clear & can_offer;
    Mask success_b = attacked & ~bad;
    if (k < maxN)
      memo[row] = success_w;
    ++row;
    layer.clears[0] += std::popcount(success_w);
    layer.clears[1] += std::popcount(success_b);
    layer.total += 32 - k;
  }
  if (row != choose[32][k] || layer.total != 32 * choose[31][k])
    throw std::logic_error("subset count");
  return memo;
}
void report(int n, int side) {
  Count win = 0, draw = 0, loss = 0;
  for (int k = 0; k <= n; k++) {
    auto layer = layers[k];
    Count weight = 2 * choose[32][n - k];
    Count success = layer.clears[side];
    if (k == n)
      win += weight * success;
    else
      draw += weight * success;
    loss += weight * (layer.total - success);
  }
  // The sharp bound requires a successful all-active witness.
  if (!win || win + draw + loss != 64 * choose[63][n])
    throw std::logic_error("coverage or extremum");
  int longest = 2 * n - (side && n > 1);
  if (side)
    std::swap(win, loss);
  std::cout << std::string(n, 'B') << "vB," << (side ? 'b' : 'w') << ',' << win
            << ',' << draw << ',' << loss << ',' << longest << '\n';
}
int main(int argc, char **argv) try {
  bool boundary = argc == 2 && std::string(argv[1]) == "--boundary";
  int n = boundary ? maxN : argc == 1 ? 7 : std::stoi(argv[1]);
  if (argc > 2 || n < 1 || (!boundary && n > 10))
    throw std::invalid_argument("expected bishop count 1..10");
  init();
  layers[0] = {32, {32, 32}};
  std::vector<Mask> prev{~Mask{0}};
  if (boundary)
    std::cout << "active,clear_white_turn,clear_black_turn\n";
  else
    std::cout << "material,turn,wins,draws,losses,max_plies\n";
  for (int k = 1; k <= n; k++) {
    prev = step(k, prev);
    if (boundary) {
      std::cout << k << "," << layers[k].clears[0] << "," << layers[k].clears[1]
                << "\n";
      continue;
    }
    report(k, 0);
    report(k, 1);
  }
} catch (const std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
