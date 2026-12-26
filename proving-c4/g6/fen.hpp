#pragma once
#include "antichess.hpp"
#include <cctype>
#include <sstream>
#include <stdexcept>
namespace anti {
inline Position parse(const std::string &fen) {
  std::istringstream input(fen);
  std::string board, side, castling, ep;
  if (!(input >> board >> side >> castling >> ep))
    throw std::runtime_error("invalid FEN");
  Position p;
  int rank = 7, file = 0;
  const std::string pieces = " PNBRQK";
  for (char c : board) {
    if (c == '/') {
      if (file != 8 || rank == 0)
        throw std::runtime_error("invalid rank");
      --rank;
      file = 0;
      continue;
    }
    if (c >= '1' && c <= '8') {
      file += c - '0';
      continue;
    }
    auto type = pieces.find(char(std::toupper(c)));
    if (type == std::string::npos || !type || file >= 8)
      throw std::runtime_error("invalid piece");
    p.squares[rank * 8 + file++] = uint8_t(type | (std::islower(c) ? 8 : 0));
  }
  if (rank != 0 || file != 8 || (side != "w" && side != "b"))
    throw std::runtime_error("invalid FEN");
  p.side = side == "b";
  if (ep != "-") {
    if (ep.size() != 2 || ep[0] < 'a' || ep[0] > 'h' ||
        ep[1] != (p.side ? '3' : '6'))
      throw std::runtime_error("invalid en passant");
    p.ep = (ep[1] - '1') * 8 + ep[0] - 'a';
    if (p.squares[p.ep] ||
        p.squares[p.ep + (p.side ? 8 : -8)] != (Pawn | ((1 - p.side) << 3)))
      throw std::runtime_error("missing en passant pawn");
  }
  return p;
}
} // namespace anti
