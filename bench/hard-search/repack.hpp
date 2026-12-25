// Optional experiment. When a fixed arena fills, visit only reachable
// open nodes and target strategy edges, then renumber that graph in place.
// The relocation array costs four temporary bytes per slot.
struct Repack {
  Compact &search;
  U rootTurn;
  std::vector<U> map;

  void mark(U id, U turn) {
    if (map[id])
      return;
    map[id] = 1;
    auto &n = search.tree[id];
    // Opponent successes can refute target moves. Once their proof
    // data are discarded they must never become cache or certificate roots.
    if (n.excluded() ||
        (n.solved() && (turn ^ unsigned(n.pn != 0)) != search.target)) {
      n.move |= 0x8000;
      n.first = 0;
      n.pending = 0;
      return;
    }
#ifdef HARD_SEED
    if (n.pending == graft::marker)
      return;
#endif
    if (!n.pn && n.first) {
      U best = n.first;
      while (best && search.tree[best].dn)
        best = search.tree[best].next;
      if (!best)
        throw std::logic_error("cannot compact incomplete win");
      n.first = best;
      n.pending = 0;
      search.tree[best].next = 0;
    }
    for (U j = n.first; j; j = search.tree[j].next)
      mark(j, 1 - turn);
  }
  void collect() {
    U old = search.used;
    map.resize(size_t(old) + 1);
    mark(1, rootTurn);
    U live = 0;
    for (U i = 1; i <= old; ++i)
      if (map[i])
        map[i] = ++live;
    for (U i = 0; i < (1u << search.bits); ++i) {
      auto &entry = search.cache[i];
      if (entry.id) {
        entry.id = search.tree[entry.id].excluded() ? 0 : map[entry.id];
      }
    }
    for (U i = 1; i <= old; ++i)
      if (map[i]) {
        Slot n = search.tree[i];
#ifdef HARD_SEED
        if (n.pending != graft::marker)
#endif
          n.first = map[n.first];
        n.next = map[n.next];
        search.tree[map[i]] = n;
      }
    search.used = live;
    std::cerr << "#repacked " << old << ' ' << live << ' ' << search.expanded
              << '\n';
  }
};
