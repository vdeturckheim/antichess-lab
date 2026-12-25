#include <algorithm>
#include <array>
#define main unused_expand_main
#include "../frontier/expand.cpp"
#undef main
#include "lemma.hpp"
int main(int argc, char **argv) {
  stacked = argc==2 && std::string_view(argv[1])=="stacked";
  prepare();
  std::cout << "allowed_files,min_white,stalemate_fen\n";
  for (int mask = 0; mask < 256; ++mask) {
    std::string files;
    for (int i = 0; i < 8; ++i)
      if (mask & bit(i))
        files += char('a' + i);
    std::cout << (files.empty() ? "-" : files) << ",";
    int n = 2;
    for (; n <= 16; ++n)
      if (candidate(mask, n))
        break;
    if (n > 16) {
      std::cout << ">16,-\n";
      continue;
    }
    Position p{};
    int cnt = 0;
    for (int i = 0; i < 64; ++i)
      if (piece[i]) {
        ++cnt;
        p.squares[i] = std::array{Empty, Bishop, Rook, Knight, Pawn}[piece[i]];
        piece[i] = 0;
      }
    if (cnt != n)
      throw std::runtime_error("wrong count");
    for (int i = 0; i < 64; ++i)
      if (!tone(i) && !p.squares[i] && (enemySquare < 0 || enemySquare == i)) {
        p.squares[i] = 8 | Bishop;
        if (!legal(p).count)
          break;
        p.squares[i] = 0;
      }
    if (legal(p).count ||
        std::count(p.squares, p.squares + 64, 8 | Bishop) != 1)
      throw std::runtime_error("invalid witness");
    std::cout << n << "," << fen(p, 0, 1) << "\n";
  }
}
