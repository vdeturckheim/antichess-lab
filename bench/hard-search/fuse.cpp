// Build a compact, exact-state index after minimizing the union of all
// checked strategies. The graph may be much smaller than the expanded
// proof forest. This is a search hint only. Final replay remains mandatory.
#define MERGE_LIBRARY
#include "../frontier/merge.cpp"
#define CERT_LIBRARY
#include "check-dag.cpp"
#include "seed.hpp"
#include <cstring>
using namespace anti;
struct Pack {
  unsigned bits;
  size_t filled = 0;
  std::vector<graft::Entry> table;
  std::vector<graft::Edge> entries;
  explicit Pack(unsigned b)
      : bits(b), table(1ull << b), entries(pool.size() + 1) {}
  void encode() {
    // One addressable root per distinct graph vertex. An edge keeps its
    // own incoming move while borrowing the successor's entire child range.
    for (Id i = 0; i < pool.size(); i++) {
      auto &n = pool[i];
      require(n.cost < inf && n.win == bool(n.pos.side));
      require(entries.size() + n.strategy.size() < 4000000000ull);
      entries[i + 1].first = entries.size();
      entries[i + 1].count = n.strategy.size();
      entries.resize(entries.size() + n.strategy.size());
      if (n.strategy.empty())
        continue;
      Board b(n.pos);
      auto &e = table[graft::address(b, bits)];
      auto span = graft::Id(std::min<Cost>(UINT32_MAX, n.cost));
      if (!e.id)
        ++filled;
      if (!e.id || span > e.span)
        e = {b, i + 1, span};
    }
    for (Id i = 0; i < pool.size(); i++) {
      Id at = entries[i + 1].first;
      for (auto edge : pool[i].strategy) {
        require(pool[edge.to].cost < pool[i].cost);
        auto &item = entries[at++];
        item = entries[edge.to + 1];
        auto m = edge.m;
        item.move = m.from | (m.to << 6) | (m.promotion << 12);
      }
    }
  }
  void save(const char *name) const {
    graft::Header header{graft::tag, bits, graft::Id(entries.size())};
    std::ofstream f(name, std::ios::binary);
    f.write(reinterpret_cast<const char *>(&header), sizeof header);
    f.write(reinterpret_cast<const char *>(table.data()),
            table.size() * sizeof(graft::Entry));
    f.write(reinterpret_cast<const char *>(entries.data()),
            entries.size() * sizeof(graft::Edge));
    f.close();
    require(bool(f));
  }
};
int main(int argc, char **argv) try {
  require(argc == 4);
  auto root = parse(argv[1]);
  unsigned bits = std::stoul(argv[2]);
  require(bits >= 8 && bits <= 25);
  int clock;
  std::string token, line;
  std::istringstream fields(argv[1]);
  require(bool(fields >> token >> token >> token >> token >> clock) &&
          clock >= 0);
  size_t files = 0, streams = 0;
  while (std::getline(std::cin, line)) {
    std::istringstream in(line);
    std::string name;
    require(bool(in >> name));
    auto p = root;
    int quiet = clock;
    while (in >> token) {
      auto moves = legal(p);
      int j = 0;
      while (j < moves.count && uci(moves.items[j]) != token)
        ++j;
      require(j < moves.count);
      auto m = moves.items[j];
      quiet = cert::zero(p, m) ? 0 : quiet + 1;
      p = play(p, m);
    }
    std::ifstream f(name);
    require(bool(f));
    if (name.ends_with(".dag")) {
      cert::Replay checked{f};
      checked.verify(p, quiet);
      // Sort exact positions for a reproducible tie-break in minimize.
      std::vector<std::string> keys;
      for (auto &[k, _] : checked.states)
        keys.push_back(k);
      std::sort(keys.begin(), keys.end());
      for (auto &k : keys) {
        Position q;
        std::memcpy(&q, k.data(), sizeof q);
        if (indexOf.try_emplace(k, pool.size()).second)
          pool.push_back(State{q, bool(q.side)});
      }
      ++streams;
    } else {
      std::string json;
      require(bool(std::getline(f, json)) && f.peek() == EOF);
      Reader r{json};
      auto id = r.visit(p);
      require(r.s.empty() && pool[id].win == bool(p.side));
    }
    ++files;
  }
  require(files);
  std::cerr << "ingested," << files << ',' << streams << ',' << pool.size()
            << '\n';
  minimize();
  Pack packed(bits);
  packed.encode();
  packed.save(argv[3]);
  std::cerr << "encoded," << packed.filled << ',' << packed.entries.size()
            << '\n';
} catch (std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
