#pragma once
#include "src/antichess.hpp"
#include <string>

// Group work proposals only. Identity for the history, the search request
// and both verifiers remains the original, unmodified position.
inline std::string searchKey(anti::Position b) {
    if (b.ep >= 0) {
        const auto moves = anti::legal(b);
        bool active = false;
        for (int i = 0; i < moves.count; ++i) {
            const auto m = moves.items[i];
            if (m.to == b.ep && anti::kind(b.squares[m.from]) == anti::Pawn) {
                active = true;
                break;
            }
        }
        if (!active) b.ep = -1;
    }
    static_assert(sizeof(b) == 66);
    return {reinterpret_cast<const char*>(&b), sizeof(b)};
}
