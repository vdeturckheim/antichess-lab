#pragma once
#include "../neural/oracle.hpp"
#include <vector>

namespace anti {
// The network was trained only on smaller positions. The quantities
// below are features for a cost regression, never proof conditions.
inline void appendWdl(std::vector<int> &x, const Position &p, const Moves &m) {
    static const Oracle model("bench/neural-next/model.txt");
    auto root = model.predict(p);
    int best = -20000, second = -20000, total = 0;
    for (int i = 0; i < m.count; ++i) {
        auto q = play(p, m.items[i]);
        auto pred = model.predict(q);
        int score = std::lround(10000 * (pred.loss - pred.win));
        total += score;
        if (score > best) {
            second = best;
            best = score;
        } else second = std::max(second, score);
    }
    x.insert(x.end(), {int(std::lround(10000 * root.win)),
                       int(std::lround(10000 * root.draw)), best,
                       best - second, total / m.count});
}
}
