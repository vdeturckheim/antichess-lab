#pragma once
// UCI strings compare file before rank. A missing suffix sorts before
// any promotion. Promotion order is alphabetical, including king.
inline unsigned uciOrder(anti::Move m) {
    auto square=[](unsigned s){return (s%8)*8+s/8;};
    return ((square(m.from)*64+square(m.to))<<8)
        + (m.promotion?unsigned(" pnbrqk"[m.promotion]):0u);
}
