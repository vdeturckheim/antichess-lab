// Invoked only while reading an existing proposal with the separate
// recovery executable. Always consume the original input edge below.
// The two normal verifiers are the sole authority on the new stream.
if (const char* flag = getenv("PILOT_DTZ_LOOKAHEAD");
    flag && std::string_view(flag) == "1" &&
    __builtin_popcountll(b.side[0] | b.side[1]) <= 6) {
    auto distance = [&](Move m) {
        auto reply = b.after(m);
        MoveBuffer<MaxMoves> forced;
        expand(reply, tables, forced);
        if (forced.count != 1 || !(reply.side[s.side] & bit(forced.moves[0].to))) return -1;
        auto next = reply.after(forced.moves[0]);
        if (!next.side[0] || !next.side[1]) return -1;
        return distanceToReset(next);
    };
    // A capture resets the clock. Our stock verifiers count the next
    // reset itself in the quiet bound, so avoid distances above 99.
    int risk = distance(*m);
    if (risk >= 100) {
        int best = 100;
        for (auto it = list.moves; it != end; ++it) {
            int gap = distance(*it);
            if (gap < 1 || gap >= best) continue;
            auto candidate = b.after(*it);
            if (wdl_filter::query(candidate) != -1) continue;
            entry->second = *it;
            best = gap;
        }
        cerr << "drop\t" << uci(*m) << '\t' << risk << '\t' << uci(entry->second)
             << '\t' << best << '\n';
    }
}
