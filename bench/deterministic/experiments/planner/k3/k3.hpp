#pragma once
#include "src/board.hpp"
#include <bit>
#include <cstdint>
#include <vector>

// Reachability relaxation. White has a single nonroyal king and Black
// has one or two men. White never gains another piece, so any nonterminal
// successor belongs to the same class. En passant cannot affect play.
namespace k3 {
using namespace anti;
using Index = std::uint32_t;
constexpr Index radix = 1 + 6 * 64;
constexpr Index capacity = radix * radix * 128;
inline std::vector<std::uint8_t> reachable;
inline std::uint64_t excluded = 0;

// The two codes are sorted by piece kind and then square. Code zero
// denotes the absent first man. Include side to move in the low bit.
inline Index index(const Board &b) {
    Index a = 0, z = 0;
    for (unsigned kind = 1; kind <= 6; ++kind) {
        for (Bits mask = b.side[1] & b.pieces[kind]; mask; mask &= mask - 1) {
            a = z;
            z = 1 + 64 * (kind - 1) + low(mask);
        }
    }
    return (a * radix + z) * 128 + 2 * low(b.side[0]) + b.turn;
}

inline bool skip(const Board &b) {
    if (reachable.empty() || !std::has_single_bit(b.side[0]) ||
        !(b.side[0] & b.pieces[King]) || !b.side[1] ||
        std::popcount(b.side[1]) > 2 || reachable[index(b)]) return false;
    ++excluded;
    return true;
}
} // namespace k3
