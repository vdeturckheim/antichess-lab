// Ingest exact winning trees for one side. Regenerate all legal replies and
// validate every outcome before writing the read-only mapped pool.
#include "../../src/fen.hpp"
#include "seed.hpp"
#include <algorithm>
#include <fstream>
#include <iostream>
#include <vector>
using namespace graft;
std::string uci(Move m) {
  std::string s{char('a' + m.from % 8), char('1' + m.from / 8),
                char('a' + m.to % 8), char('1' + m.to / 8)};
  if (m.promotion)
    s.push_back(" pnbrqk"[m.promotion]);
  return s;
}
void require(bool ok) {
  if (!ok)
    throw std::runtime_error("invalid certificate or manifest");
}
struct Builder {
  bool black = true;
  unsigned bits;
  size_t files = 0, occupied = 0;
  std::vector<Entry> table;
  std::vector<Edge> nodes;
  std::string_view json;
  std::vector<Position> history;
  explicit Builder(unsigned b) : bits(b), table(1ull << b), nodes(1) {}
  void take(std::string_view token) {
    require(json.starts_with(token));
    json.remove_prefix(token.size());
  }
  Id visit(Position p, Id id, int clock) {
    require(history.size() <= 512);
    take(p.side == black ? R"({"outcome":"win","children":[)"
                : R"({"outcome":"loss","children":[)");
    auto moves = legal(p);
    bool enemy = false;
    for (auto pc : p.squares)
      if (pc && color(pc) != p.side)
        enemy = true;
    bool terminal = !enemy || moves.count == 0;
    if (terminal)
      require((p.side == black) == enemy);
    else {
      require(clock < 99);
      for (const auto &q : history)
        require(q.side != p.side || std::memcmp(q.squares, p.squares, 64));
    }
    history.push_back(p);
    unsigned count = terminal ? 0 : p.side == black ? 1 : moves.count;
    require(nodes.size() + count < 4000000000ull);
    Id first = nodes.size();
    nodes[id].count = count;
    nodes[id].first = first;
    nodes.resize(first + count);
    Id span = 1;
    for (Id i = 0; i < count; i++) {
      if (i)
        take(",");
      take(R"({"move":")");
      auto key = json.substr(0, json.find('"'));
      int j = 0;
      while (j < moves.count && uci(moves.items[j]) != key)
        ++j;
      require(j < moves.count);
      Move m = moves.items[j];
      moves.items[j] = moves.items[--moves.count];
      take(key);
      take(R"(","proof":)");
      nodes[first + i].move = m.from | (m.to << 6) | (m.promotion << 12);
      span += visit(
          play(p, m), first + i,
          kind(p.squares[m.from]) == Pawn || p.squares[m.to] ? 0 : clock + 1);
      take("}");
    }
    take("]}");
    history.pop_back();
    if (count) {
      Board b(p);
      auto &e = table[address(b, bits)];
      // Retain the shorter proof for a repeated exact board. For unrelated
      // collisions retain the larger proof, which costs more to rediscover.
      if (!e.id)
        ++occupied;
      if (!e.id ||
          (std::memcmp(&b, &e.board, sizeof b) ? span > e.span : span < e.span))
        e = {b, id, span};
    }
    return span;
  }
};
#ifndef HARD_IMPORT_LIBRARY
int main(int argc, char **argv) try {
  if (argc != 3 && !(argc == 4 && std::string_view(argv[3]) == "white"))
    throw std::runtime_error("import bits output.bin [white] < manifest.tsv");
  unsigned bits = std::stoul(argv[1]);
  require(bits >= 1 && bits <= 26);
  Builder builder(bits);
  builder.black = argc == 3;
  std::string line, json;
  while (std::getline(std::cin, line)) {
    auto split = line.find('\t');
    require(split != std::string::npos);
    auto fen = line.substr(split + 1);
    std::ifstream input(line.substr(0, split));
    require(bool(std::getline(input, json)) && input.peek() == EOF);
    std::istringstream fields(fen);
    std::string word;
    int clock;
    require(bool(fields >> word >> word >> word >> word >> clock) &&
            clock >= 0);
    builder.json = json;
    auto id = builder.nodes.size();
    builder.nodes.emplace_back();
    builder.visit(parse(fen), id, clock);
    require(builder.json.empty());
    ++builder.files;
  }
  require(builder.files > 0);
  Header h{builder.black ? tag : whiteTag, bits, Id(builder.nodes.size())};
  std::ofstream file(argv[2], std::ios::binary);
  file.write(reinterpret_cast<const char *>(&h), sizeof h);
  file.write(reinterpret_cast<const char *>(builder.table.data()),
             builder.table.size() * sizeof(Entry));
  file.write(reinterpret_cast<const char *>(builder.nodes.data()),
             builder.nodes.size() * sizeof(Edge));
  file.close();
  require(bool(file));
  std::cerr << "files=" << builder.files << " nodes=" << (h.count - 1)
            << " entries=" << builder.occupied << '\n';
} catch (const std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
#endif
