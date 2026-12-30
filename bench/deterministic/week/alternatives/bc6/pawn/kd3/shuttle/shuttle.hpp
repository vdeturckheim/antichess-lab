#pragma once
#include "src/board.hpp"

namespace shuttle {
// A sufficient condition under which 'target' cannot force a win.
// It says nothing about whether its opponent can force a win.
inline bool mobile(anti::Bits bishops, anti::Bits friendly) {
    using namespace anti;
    // Only a single diagonal step is needed. Opposing knights can be
    // taken, so they are spare squares on the attacker's complex.
    for (; bishops; bishops &= bishops-1) {
        int s = low(bishops);
        if ((tables.attacks[0][s] | tables.attacks[1][s]) & ~friendly)
            return true;
    }
    return false;
}

inline bool denied(const anti::Board& b, unsigned target) {
    using namespace anti;
    if (target > 1) return false;
    const Bits us=b.side[target], them=b.side[target^1];
    const Bits ownB=us & b.pieces[Bishop];
    const Bits foeB=them & b.pieces[Bishop];
    if (!ownB || !foeB || b.ep >= 0) return false;
    if (us & ~(b.pieces[Bishop] | b.pieces[Pawn])) return false;
    constexpr Bits a1=0xaa55aa55aa55aa55ULL;
    const Bits complex=(ownB & a1) ? a1 : ~a1;
    if (us & ~complex) return false;
    // The opposing pawns and bishops stay on the other complex. All
    // opposing knights must sit on ours so their attacks miss it.
    if (them & ~(((b.pieces[Pawn] | foeB) & ~complex) |
                 (b.pieces[Knight] & complex))) return false;
    Bits pawns=us & b.pieces[Pawn];
    if (pawns) {
        // Fixed pawn pairs. No en passant, double step or promotion.
        Bits blockers=them & b.pieces[Pawn];
        if (pawns & ~(target ? (blockers << 8) : (blockers >> 8)))
            return false;
        for (; pawns; pawns &= pawns-1)
            if (tables.attacks[target][low(pawns)] & them) return false;
    }
    return mobile(ownB,us) && mobile(foeB,them);
}
}
