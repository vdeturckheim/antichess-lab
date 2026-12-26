#pragma once
#include <cstdint>

#ifdef __CUDACC__
#define HD __host__ __device__
#else
#define HD
#endif

namespace anti {
enum Piece : uint8_t { Empty, Pawn, Knight, Bishop, Rook, Queen, King };
struct Position {
    uint8_t squares[64]{};
    uint8_t side = 0;
    int8_t ep = -1;
};
struct Move {
    uint8_t from, to, promotion;
};
constexpr int MaxMoves = 512;
struct Moves {
    Move items[MaxMoves];
    int count = 0;
};
HD inline int color(uint8_t piece) { return (piece >> 3) & 1; }
HD inline int kind(uint8_t piece) { return piece & 7; }
HD inline bool inside(int x, int y) { return x >= 0 && x < 8 && y >= 0 && y < 8; }
HD inline void append(Moves& list, int from, int to, bool promote) {
    if (promote) {
        for (int p = Knight; p <= King; ++p)
            list.items[list.count++] = {uint8_t(from), uint8_t(to), uint8_t(p)};
    } else list.items[list.count++] = {uint8_t(from), uint8_t(to), 0};
}
HD inline Moves legal(const Position& pos) {
    Moves captures{}, quiet{};
    constexpr int dx[] = {1, 1, 0, -1, -1, -1, 0, 1};
    constexpr int dy[] = {0, 1, 1, 1, 0, -1, -1, -1};
    constexpr int nx[] = {1, 2, 2, 1, -1, -2, -2, -1};
    constexpr int ny[] = {2, 1, -1, -2, -2, -1, 1, 2};
    for (int from = 0; from < 64; ++from) {
        auto piece = pos.squares[from];
        if (!piece || color(piece) != pos.side) continue;
        int x = from % 8, y = from / 8, type = kind(piece);
        if (type == Pawn) {
            int step = pos.side ? -1 : 1, rank = y + step;
            if (!inside(x, rank)) continue;
            bool promote = rank == 0 || rank == 7;
            for (int offset = -1; offset <= 1; offset += 2) {
                if (!inside(x + offset, rank)) continue;
                int to = rank * 8 + x + offset;
                auto target = pos.squares[to];
                if ((target && color(target) != pos.side) ||
                    (to == pos.ep && !target && pos.squares[to - step * 8] == (Pawn | ((1 - pos.side) << 3))))
                    append(captures, from, to, promote);
            }
            int to = rank * 8 + x;
            if (!pos.squares[to]) {
                append(quiet, from, to, promote);
                if (y == (pos.side ? 6 : 1) && !pos.squares[to + step * 8])
                    append(quiet, from, to + step * 8, false);
            }
            continue;
        }
        for (int d = 0; d < 8; ++d) {
            if (type == Bishop && d % 2 == 0) continue;
            if (type == Rook && d % 2 != 0) continue;
            int sx = type == Knight ? nx[d] : dx[d];
            int sy = type == Knight ? ny[d] : dy[d];
            int limit = (type == King || type == Knight) ? 1 : 7;
            for (int distance = 1; distance <= limit; ++distance) {
                int tx = x + sx * distance, ty = y + sy * distance;
                if (!inside(tx, ty)) break;
                int to = ty * 8 + tx;
                auto target = pos.squares[to];
                if (target) {
                    if (color(target) != pos.side) append(captures, from, to, false);
                    break;
                }
                append(quiet, from, to, false);
            }
        }
    }
    return captures.count ? captures : quiet;
}
HD inline Position play(Position pos, Move move) {
    auto piece = pos.squares[move.from];
    int step = pos.side ? -8 : 8;
    if (kind(piece) == Pawn && move.to == pos.ep && !pos.squares[move.to])
        pos.squares[move.to - step] = Empty;
    pos.ep = -1;
    if (kind(piece) == Pawn && int(move.to) - int(move.from) == 2 * step)
        pos.ep = move.from + step;
    pos.squares[move.from] = Empty;
    pos.squares[move.to] = move.promotion ? uint8_t(move.promotion | (pos.side << 3)) : piece;
    pos.side ^= 1;
    return pos;
}
}
