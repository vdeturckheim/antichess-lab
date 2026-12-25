#include "../../src/fen.hpp"
#include <iostream>
#include <random>
#include <string>
using namespace anti;
std::string square(int s) { return {char('a' + s % 8), char('1' + s / 8)}; }
std::string fen(const Position &p, int clock, int fullmove) {
  std::string out;
  for (int y = 7; y >= 0; --y) {
    int empty = 0;
    for (int x = 0; x < 8; ++x) {
      auto piece = p.squares[y * 8 + x];
      if (!piece) {
        ++empty;
        continue;
      }
      if (empty)
        out += char('0' + empty);
      empty = 0;
      out += " PNBRQK  pnbrqk"[piece];
    }
    if (empty)
      out += char('0' + empty);
    if (y)
      out += '/';
  }
  return out + (p.side ? " b - " : " w - ") + (p.ep < 0 ? "-" : square(p.ep)) +
         " " + std::to_string(clock) + " " + std::to_string(fullmove);
}
int main() {
  std::string key, root;
  while (std::getline(std::cin, key, '\t') && std::getline(std::cin, root)) {
    auto p = parse(root);
    std::istringstream fields(root);
    std::string part;
    int clock, number;
    if (!(fields >> part >> part >> part >> part >> clock >> number))
      return 1;
    auto l = legal(p);
    for (int j = 0; j < l.count; j++) {
      auto m = l.items[j];
      auto move = square(m.from) + square(m.to);
      if (m.promotion)
        move += " pnbrqk"[m.promotion];
      auto next =
          kind(p.squares[m.from]) == Pawn || p.squares[m.to] ? 0 : clock + 1;
      std::cout << key << move << '\t' << fen(play(p, m), next, number + p.side)
                << '\n';
    }
  }
  return 0;
}
