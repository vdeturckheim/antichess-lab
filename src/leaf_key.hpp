#pragma once
#include "board.hpp"
namespace anti {
// Six ten-bit (piece, square) fields with zero padding. Turn is separate.
struct Leaf {
  Bits key, offset;
  unsigned bytes;
  signed char sign;
  unsigned char turn, shard, reserved;
};
constexpr unsigned leafSlots = 1u << 22;
HD inline Bits leafKey(const Board &b) {
  Bits x = 0;
  for (int k = 1; k <= 6; ++k)
    for (Bits mask = b.pieces[k]; mask; mask &= mask - 1) {
      int s = low(mask);
      x = (x << 10) | ((k + (b.side[1] & bit(s) ? 8 : 0)) << 6) | s;
    }
  return x | ((b.ep < 0 ? 0ULL : 1ULL + b.ep % 8) << 60);
}
HD inline unsigned leafHash(Bits k, int turn) {
  k ^= (k >> 31) ^ turn;
  return (k * 0x9e3779b97f4a7c15ULL) >> 42;
}
}
