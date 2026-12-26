#pragma once
#include "../../src/board.hpp"
#include <algorithm>
#include <array>
#include <bit>
#include <cmath>
#include <fstream>
#include <stdexcept>
#include <string>

namespace anti {

// A cold-clock side-to-move estimate. Never a tablebase or a proof value.
struct WDLProbs {
    float win, draw, loss;
};
namespace neural {
constexpr int input = 64, hidden = 32;
using Features = std::array<float, input>;
struct Parameters {
    float w[input][hidden]{}, b[hidden]{}, v[3][hidden]{}, c[3]{};
};
inline Features features(const Board& root) {
    Features x{};
    for (int j = 0; j < 2; ++j) {
        auto p = root;
        p.turn ^= j;
        if (j) p.ep = -1;
        Bits own = p.side[p.turn], enemy = p.side[p.turn ^ 1];
        int count = std::popcount(own);
        x[12 + j] = count * 0.5f;
        x[14 + j] = count == 1;
        float* t = x.data() + 16 + j * 24;
        for (int k = Pawn; k <= King; ++k) {
            auto pieces = p.pieces[k] & own;
            x[6 * j + k - 1] = std::popcount(pieces);
            for (; pieces; pieces &= pieces - 1) {
                auto s = low(pieces);
                int file = s % 8, rank = p.turn ? 7 - s / 8 : s / 8;
                if (k == Pawn) {
                    t[0] += rank / 6.f;
                    t[1] += rank >= 5;
                    t[2] += rank == 1;
                    t[3] += rank < 7 && ((own | enemy) & bit(s + (p.turn ? -8 : 8)));
                }
                t[4] += (file == 0 || file == 7 || rank == 0 || rank == 7);
                t[5] += (std::min(file, 7 - file) + std::min(rank, 7 - rank)) / 6.f;
            }
        }
        MoveBuffer<256> moves;
        expand(p, tables, moves);
        int n = std::max(0, moves.count);
        t[6] = std::min(n, 32) / 16.f;
        t[7] = n == 1;
        t[8] = n == 0;
        Bits offered = offerTargets(p, tables);
        int offers = 0;
        Bits caps = 0, movers = 0;
        for (int i = 0; i < std::min(n, 256); ++i) {
            auto m = moves.moves[i];
            auto dst = bit(m.to);
            offers += (dst & offered) != 0;
            movers |= bit(m.from);
            caps |= dst & enemy;
            if (m.promotion) t[9] = 1;
        }
        t[10] = caps != 0;
        t[11] = std::popcount(caps);
        t[12] = std::popcount(movers);
        t[13] = offers > 0;
        t[14] = offers / float(std::max(n, 1));
        t[15] = std::min(offers, 8) / 4.f;
        t[16] = std::popcount(own & offered);
        t[17] = own && own == (own & offered);
        for (int k = Pawn; k <= King; ++k)
            t[17 + k] = std::popcount(caps & p.pieces[k]);
    }
    return x;
}
inline WDLProbs forward(const Parameters& p, const Features& x, float* h) {
    std::copy_n(p.b, hidden, h);
    for (int i = 0; i < input; ++i) {
        if (!x[i]) continue;
        for (int j = 0; j < hidden; ++j) h[j] += p.w[i][j] * x[i];
    }
    for (int j = 0; j < hidden; ++j) h[j] = std::max(h[j], 0.f);
    float y[3];
    for (int k = 0; k < 3; ++k) {
        float v = p.c[k];
        for (int j = 0; j < hidden; ++j) v += p.v[k][j] * h[j];
        y[k] = v;
    }
    float mx = *std::max_element(y, y + 3), sum = 0;
    for (auto& v : y) sum += v = std::exp(v - mx);
    return {y[0] / sum, y[1] / sum, y[2] / sum};
}
inline void mapWeights(Parameters& p, auto f) {
    for (auto& row : p.w) for (auto& v : row) f(v);
    for (auto& v : p.b) f(v);
    for (auto& row : p.v) for (auto& v : row) f(v);
    for (auto& v : p.c) f(v);
}
} // namespace neural

class Oracle {
    neural::Parameters params;
public:
    explicit Oracle(const std::string& path) {
        std::ifstream file(path);
        std::string header;
        if (!(file >> header) || header != "antichess-wdl-v1")
            throw std::runtime_error("invalid oracle header");
        neural::mapWeights(params, [&](float& v) {
            if (!(file >> v) || !std::isfinite(v) || std::abs(v) > 100.f)
                throw std::runtime_error("invalid oracle weight");
        });
        if (file >> header) throw std::runtime_error("unexpected oracle data");
    }
    WDLProbs predict(const Board& p) const {
        float h[neural::hidden];
        return neural::forward(params, neural::features(p), h);
    }
    WDLProbs predict(const Position& p) const { return predict(Board(p)); }
};
} // namespace anti
