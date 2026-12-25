// Summarize BBvK by bishop square colors using only the published bytes.
#include <cstdlib>
#include <iostream>
#include <stdexcept>
struct Stats {
  int wins = 0, draws = 0, losses = 0, depth = -1, examples = 0;
};
int main() {
  Stats results[2][2]{};
  for (int b = 0; b < 65; ++b)
    for (int k = 0; k < 65; ++k)
      for (int a = 0; a < 65; ++a)
        for (int t = 0; t < 2; ++t) {
          int lo = std::cin.get(), hi = std::cin.get();
          if (hi < 0)
            throw std::runtime_error("short BBvK table");
          int r = lo + 256 * (hi >= 128 ? hi - 256 : hi);
          if (b >= 64 || k >= 64 || a >= b || a == k || b == k)
            continue;
          int opposite = (a + (a / 8) + b + (b / 8)) % 2;
          auto &s = results[opposite][t];
          s.wins += r > 0;
          s.draws += !r;
          s.losses += r < 0;
          int d = std::abs(r) - 1;
          if (d > s.depth) {
            s.examples = 0;
            s.depth = d;
          }
          if (d == s.depth)
            ++s.examples;
        }
  if (std::cin.get() != EOF)
    throw std::runtime_error("long BBvK table");
  std::cout << "bishop_colors,turn,wins,draws,losses,max_plies,at_max\n";
  for (int c : {0, 1})
    for (int t : {0, 1}) {
      auto &s = results[c][t];
      std::cout << (c ? "opposite" : "same") << "," << (t ? "b" : "w") << ","
                << s.wins << "," << s.draws << "," << s.losses << "," << s.depth
                << "," << s.examples << "\n";
    }
}
