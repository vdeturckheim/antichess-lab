#include "k3.hpp"
#include <chrono>
#include <fstream>
#include <iostream>
#include <stdexcept>

namespace k3 {
bool valid(Index code) {
    // No unpromoted pawn on either back rank.
    return code == 0 || code > 64 || (code >= 9 && code <= 56);
}

template<class Callback>
void enumerate(Callback process) {
    for (Index a = 0; a < radix; ++a) {
        for (Index z = a + 1; z < radix; ++z) {
            if (!valid(a) || !valid(z)) continue;
            Board base{};
            base.ep = -1;
            for (auto code : {a, z}) {
                if (!code) continue;
                Bits piece = bit((code - 1) % 64);
                base.side[1] |= piece;
                base.pieces[(code - 1) / 64 + 1] |= piece;
            }
            if (a && std::popcount(base.side[1]) != 2) continue;
            for (unsigned square = 0; square < 64; ++square) {
                if (base.side[1] & bit(square)) continue;
                for (unsigned turn = 0; turn <= 1; ++turn) {
                    Board b = base;
                    b.turn = turn;
                    b.side[0] = bit(square);
                    b.pieces[King] |= bit(square);
                    Index id = (a * radix + z) * 128 + 2 * square + turn;
                    if (index(b) != id) throw std::logic_error("index mismatch");
                    Expansion moves;
                    expand(b, tables, moves);
                    if (moves.count < 0 || moves.count > 64)
                        throw std::logic_error("unexpected mobility");
                    process(id, b, moves);
                }
            }
        }
    }
}

void build() {
    std::vector<Index> offset(capacity + 1), queue;
    std::vector<std::uint8_t> remaining(capacity);
    reachable.resize(capacity);
    Index positions = 0;
    auto win = [&](Index id) {
        queue.push_back(id);
        reachable[id] = 1;
    };

    // Black needs one successful continuation. White must have at least
    // one legal move, and every legal reply must retain the Black win.
    enumerate([&](Index id, const Board &b, const Expansion &moves) {
        ++positions;
        remaining[id] = b.turn ? 1 : moves.count;
        if (b.turn && !moves.count) win(id); // Black stalemate
        for (int j = 0; j < moves.count; ++j) {
            Board child = b.after(moves.moves[j]);
            if (!child.side[0]) continue; // White has no men and wins.
            if (!child.side[1]) {
                if (--remaining[id] == 0) win(id);
                continue;
            }
            ++offset[index(child) + 1];
        }
    });
    for (Index i = 1; i <= capacity; ++i) offset[i] += offset[i - 1];
    std::vector<Index> parent(offset.back());
    {
        auto next = offset;
        enumerate([&](Index id, const Board &b, const Expansion &moves) {
            for (int j = 0; j < moves.count; ++j) {
                Board child = b.after(moves.moves[j]);
                if (child.side[0] && child.side[1])
                    parent[next[index(child)]++] = id;
            }
        });
    }
    // Least fixed point. An unseeded cycle cannot prove itself.
    for (std::size_t i = 0; i < queue.size(); ++i) {
        Index v = queue[i];
        for (Index j = offset[v]; j < offset[v + 1]; ++j) {
            Index p = parent[j];
            if (!reachable[p] && --remaining[p] == 0) win(p);
        }
    }
    std::cout << positions << ',' << offset.back() << ',' << queue.size() << ',';
}
} // namespace k3

int main(int argc, char **argv) try {
    if (argc != 2) throw std::runtime_error("usage: build-table FILE");
    auto start = std::chrono::steady_clock::now();
    k3::build();
    std::ofstream out(argv[1], std::ios::binary);
    out.write(reinterpret_cast<const char *>(k3::reachable.data()), k3::capacity);
    out.close();
    if (!out) throw std::runtime_error("table write failed");
    auto elapsed = std::chrono::steady_clock::now() - start;
    std::cout << std::chrono::duration<double>(elapsed).count() << '\n';
} catch (const std::exception &e) {
    std::cerr << e.what() << '\n';
    return 1;
}
