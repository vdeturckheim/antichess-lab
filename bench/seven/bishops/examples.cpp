// Replay complete lines whose Black replies are all forced captures.
#include "../../../src/fen.hpp"
#include <iostream>
using namespace anti;
std::string square(int i) { return {char('a' + i % 8), char('1' + i / 8)}; }
void require(bool ok) {
  if (!ok)
    throw std::runtime_error("invalid bishop example");
}
int main() try {
  std::string label, fen, line;
  int examples = 0;
  while (std::getline(std::cin, label, '\t')) {
    require(std::getline(std::cin, fen, '\t') && std::getline(std::cin, line));
    Position p = parse(fen);
    int bishop[2][2] = {};
    for (int i = 0; i < 64; ++i)
      if (auto pc = p.squares[i]) {
        require(kind(pc) == Bishop);
        ++bishop[color(pc)][(i + i / 8) & 1];
      }
    require(bishop[1][0] + bishop[1][1] == 1);
    int inactive = bishop[0][bishop[1][0]];
    int active = bishop[0][bishop[1][1]];
    require(active > 0 && active + inactive < 32);
    require(label == (inactive ? "draw" : p.side ? "loss" : "win"));
    int expected = 2 * active - p.side;
    std::istringstream moves(line);
    std::string uci;
    int plies = 0;
    while (moves >> uci) {
      auto l = legal(p);
      int j = 0;
      while (j < l.count &&
             square(l.items[j].from) + square(l.items[j].to) != uci)
        j++;
      require(j < l.count);
      auto m = l.items[j];
      require(p.side ? (l.count == 1 && p.squares[m.to] == Bishop)
                     : !p.squares[m.to]);
      p = play(p, m);
      plies++;
    }
    require(plies == expected && p.side == 0);
    std::cout << label << "," << plies << " plies," << inactive
              << " inactive\n";
    ++examples;
  }
  require(examples == 4);
} catch (const std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
