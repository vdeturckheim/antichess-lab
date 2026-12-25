// Independent inverse construction. Keep only successful White-turn states.
// This uses neither the dense table's indexing nor its sliding move generator.
#include <array>
#include <bit>
#include <cmath>
#include <cstdint>
#include <iostream>
#include <stdexcept>
#include <string>
#include <unordered_map>
using Mask = std::uint32_t;
using U = std::uint64_t;
using Map = std::unordered_map<Mask, Mask>;
Mask bit(int i) { return Mask(1) << i; }
Mask lines[32];
void init() {
  // Use the other color complex, indexed column-first.
  for (int i = 0; i < 32; i++)
    for (int j = 0; j < 32; j++) {
      int x = i / 4, y = 2 * (i % 4) + 1 - (x & 1);
      int a = j / 4, b = 2 * (j % 4) + 1 - (a & 1);
      if (i != j && std::abs(x - a) == std::abs(y - b))
        lines[i] |= bit(j);
    }
}
struct Counts {
  U w = 0, b = 0;
};
Counts reverse_layer(Map &current) {
  Map larger;
  Counts c;
  for (auto [rest, targets] : current) {
    Mask forbidden = rest;
    for (auto m = rest; m; m &= m - 1)
      forbidden |= lines[std::countr_zero(m)];
    if (targets & forbidden)
      throw std::logic_error("aligned successor");
    for (auto m = targets; m; m &= m - 1) {
      int t = std::countr_zero(m);
      // Black just took a white bishop on t. The current white pieces avoid
      // both diagonals through t. The previous Black origin and potential
      // previous White origin therefore have unobstructed paths to t.
      Mask orig = lines[t] & ~forbidden;
      if (orig)
        for (auto s = lines[t]; s; s &= s - 1) {
          int src = std::countr_zero(s);
          Mask free = orig & ~(lines[src] | bit(src));
          if (free)
            larger[rest | bit(src)] |= free;
        }
      // Restore the white bishop on t. Count a successful Black-turn
      // predecessor once, from its least-indexed aligned white bishop.
      for (auto q = lines[t]; q; q &= q - 1) {
        int black = std::countr_zero(q);
        Mask others = lines[black] & rest;
        if (others & (bit(t) - 1))
          continue;
        // If two victims share a ray, the nearest capture fails immediately
        // (another victim can take Black), so testing all aligned men is safe.
        bool all = true;
        while (others) {
          Mask victim = others & -others;
          auto it = current.find((rest ^ victim) | bit(t));
          if (it == current.end() || !(it->second & victim)) {
            all = false;
            break;
          }
          others ^= victim;
        }
        c.b += all;
      }
    }
  }
  for (auto [w, b] : larger)
    c.w += std::popcount(b);
  current.swap(larger);
  return c;
}
U choose(int n, int k) {
  U r = 1;
  for (int j = 1; j <= k; ++j)
    r = r * (n - j + 1) / j;
  return r;
}
int main(int argc, char **argv) try {
  bool boundary = argc == 2 && std::string(argv[1]) == "--boundary";
  int max = boundary ? 12 : argc == 1 ? 7 : std::stoi(argv[1]);
  if (argc > 2 || max < 1 || (!boundary && max > 10))
    throw std::invalid_argument("expected bishop count 1..10");
  init();
  Map prev{{0, ~Mask(0)}};
  std::array<Counts, 13> counts{};
  counts[0] = {32, 32};
  if (boundary)
    std::cout << "active,clear_white_turn,clear_black_turn\n";
  else
    std::cout << "material,turn,wins,draws,losses,max_plies\n";
  for (int n = 1; n <= max; n++) {
    counts[n] = reverse_layer(prev);
    if (boundary) {
      std::cout << n << "," << counts[n].w << "," << counts[n].b << "\n";
      continue;
    }
    if (!counts[n].w || !counts[n].b)
      throw std::logic_error("missing witness");
    for (bool black : {false, true}) {
      auto get = [&](int k) { return 2 * (black ? counts[k].b : counts[k].w); };
      U wins = get(n), draws = 0;
      for (int k = 0; k < n; k++)
        draws += get(k) * choose(32, n - k);
      U losses = 64 * choose(63, n) - wins - draws;
      std::cout << std::string(n, 'B') << "vB," << (black ? 'b' : 'w') << ','
                << (black ? losses : wins) << ',' << draws << ','
                << (black ? wins : losses) << ','
                << (black && n > 1 ? 2 * n - 1 : 2 * n) << '\n';
    }
  }
} catch (const std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
