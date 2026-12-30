    // The small format occupies at most 119 bits (9 + 11*10).
    // For larger boards use an exact dictionary and a disjoint tag.
    // The dictionary is private to this single-process proposal, and
    // only legal moves, never interned identifiers, go into certificates.
    if (__builtin_popcountll(b.side[0] | b.side[1]) > 11) {
        static unordered_map<string,uint64_t> boards;
        string key;
        key.reserve(34);
        key.push_back(char(b.turn));
        key.push_back(char(b.ep+1));
        for (int t=1; t<=6; ++t) {
            key.push_back(char(128+t));
            for (Bits pieces=b.pieces[t]; pieces; pieces&=pieces-1) {
                int sq=low(pieces);
                key.push_back(char(sq+(b.side[1]&bit(sq)?64:0)));
            }
        }
        auto it=boards.try_emplace(std::move(key),boards.size()).first;
        return (Key(1)<<127) | it->second;
    }
