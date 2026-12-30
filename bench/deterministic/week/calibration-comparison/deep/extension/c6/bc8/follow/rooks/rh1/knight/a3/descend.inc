    // Read a descendant even if other arms kept the original root open.
    U chosen = 1;
    auto board = b.board;
    std::string startKey(key);
    if (const char* suffix = std::getenv("PILOT_DESCEND")) {
        std::string_view moves(suffix);
        while (!moves.empty()) {
            if (search.tree[chosen].pending == Compact::ref)
                chosen = search.tree[chosen].first;
            const auto& node = search.tree[chosen];
            U next = 0;
            for (U j = node.first; j; j = search.tree[j].next) {
                auto spelling = uci(search.tree[j].get());
                if (moves.starts_with(spelling)) {
                    if (next) throw std::runtime_error("ambiguous descendant");
                    next = j;
                }
            }
            if (!next) throw std::runtime_error("descendant outside searched tree");
            auto m = search.tree[next].get();
            std::string spelling = uci(m);
            board = play(board, m);
            startKey += spelling;
            moves.remove_prefix(spelling.size());
            chosen = next;
        }
    }
