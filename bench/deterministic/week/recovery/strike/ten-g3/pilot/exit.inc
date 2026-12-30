    // This Compact variant only proposes a plan. A favorable WDL probe
    // is a provisional exit. The completion step has to play out the
    // position and both independent verifiers replay every legal answer.
    if (!n.first && !n.pending && b.side[0] && b.side[1] &&
        __builtin_popcountll(b.side[0] | b.side[1]) <= pilot_limit) {
      int v = wdl_filter::query(b);
      if (policySeed && v == 2) v = U(b.turn) == target ? 1 : -1;
      if (v == (U(b.turn) == target ? 1 : -1)) {
        n.pn = v > 0 ? 0 : infinity;
        n.dn = v > 0 ? infinity : 0;
        return;
      }
    }
