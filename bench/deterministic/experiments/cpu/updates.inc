// A bounded discount for wide AND nodes. The raw sum still reaches
    // zero only when every legal continuation has an actual proof.
    U raw = them * n.pending;
    U degree = n.pending;
    for (U j = n.first; j; j = tree[j].next) {
      raw = smaller(infinity, raw + tree[j].pn);
      ++degree;
    }
    bool enabled = (discount & (U(b.turn) == target ? 1 : 2));
    U divisor = enabled && degree >= 4 ? 2 : 1;
    if (enabled && (discount & 4) && degree >= 16) divisor = 4;
    auto aggregate = [&](U sum) {
      return sum == infinity ? infinity : (sum + divisor - 1) / divisor;
    };
    n.dn = aggregate(raw);
    // First raw sum whose rounded-up quotient reaches delta. Preserve
    // saturation and never turn a finite cut into an exact result.
    U budget = delta == infinity ? infinity : smaller(infinity, (delta - 1) * divisor + 1);
