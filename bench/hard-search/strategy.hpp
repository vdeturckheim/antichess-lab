#pragma once
// Include after frontier/merge.cpp. A depth-first stream of Black moves.
// First visits use the full position. Defenses are ordered by UCI text.
void writeStrategy(std::ostream &out, Id root = 0) {
  std::vector<bool> seen(pool.size());
  auto send = [&](auto &&self, Id i) -> void {
    if (seen[i])
      return;
    seen[i] = true;
    auto &n = pool[i];
    require(n.cost != inf && n.win == bool(n.pos.side));
    if (n.strategy.empty())
      return;
    if (n.win) {
      require(n.strategy.size() == 1);
      out << uci(n.strategy[0].m) << '\n';
    } else {
      std::sort(n.strategy.begin(), n.strategy.end(),
                [](Edge a, Edge b) { return uci(a.m) < uci(b.m); });
    }
    for (auto e : n.strategy) {
      require(pool[e.to].cost < n.cost);
      self(self, e.to);
    }
  };
  send(send, root);
  if (!out)
    throw std::runtime_error("cannot write strategy");
}
