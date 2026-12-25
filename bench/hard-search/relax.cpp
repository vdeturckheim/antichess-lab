// Check a finite expanded strategy bound using square-array move generation.
// This relaxation omits clock and history checks. A positive witness must
// pass the standalone checker before it supplies an upper bound.
#include "../../src/fen.hpp"
#include <chrono>
#include <cstring>
#include <fstream>
#include <iostream>
#include <memory>
using namespace anti;
using U = unsigned;
constexpr U absent = 1000000;
struct Entry {
  Position p{};
  Move best{};
  uint8_t target = 0, lower = 0, exact = 0;
};
struct Search {
  static constexpr int bits = 22;
  std::unique_ptr<Entry[]> cache{new Entry[1 << bits]{}};
  size_t calls = 0, hits = 0;
  int target;
  Entry &slot(const Position &p) {
    uint64_t h = p.side + 3;
    for (int i = 0; i < 64; i += 8) {
      uint64_t lane;
      std::memcpy(&lane, p.squares + i, 8);
      h = (h ^ lane) * 0x9e3779b97f4a7c15ULL;
    }
    return cache[h >> (64 - bits)];
  }
  // Determine the turn-independent terminal outcome from the full board.
  static bool enemy(const Position &p) {
    for (auto pc : p.squares)
      if (pc && color(pc) != p.side)
        return true;
    return false;
  }
  U solve(const Position &p, U cap, Move *chosen = nullptr) {
    ++calls;
    if (!cap)
      return absent;
    auto &e = slot(p);
    if ((e.lower || e.exact) && e.target == target &&
        !std::memcmp(&p, &e.p, sizeof p)) {
      if (e.exact) {
        ++hits;
        if (chosen)
          *chosen = e.best;
        return e.exact <= cap ? e.exact : absent;
      }
      if (e.lower >= cap) {
        ++hits;
        return absent;
      }
    }
    bool attack = p.side == target;
    if (!enemy(p))
      return attack ? absent : 1;
    auto l = legal(p);
    if (!l.count)
      return attack ? 1 : absent;
    Move move{};
    U cost = absent;
    if (attack) {
      // Any nonterminal attack needs at least three nodes. One cannot
      // remove one's own final piece on the attacking move.
      U allowance = cap;
      for (int i = 0; i < l.count && allowance >= 3; i++) {
        auto child = solve(play(p, l.items[i]), allowance - 1);
        if (child != absent) {
          move = l.items[i];
          cost = child + 1;
          allowance = child;
        }
      }
    } else if (cap > U(l.count)) {
      // An immediate attacking terminal costs one. Every other reply
      // needs at least three nodes in a feasible strategy.
      U reserve = 0;
      uint8_t required[256];
      if (l.count > 256)
        throw std::runtime_error("move limit");
      for (int j = 0; j < l.count; j++) {
        required[j] =
            l.count == 1 ? 1 : (legal(play(p, l.items[j])).count ? 3 : 1);
        reserve += required[j];
        if (reserve >= cap)
          break;
      }
      if (reserve < cap) {
        U spent = 1;
        for (int j = l.count - 1; j >= 0; j--) {
          reserve -= required[j];
          auto c = solve(play(p, l.items[j]), cap - spent - reserve);
          if (c == absent) {
            spent = absent;
            break;
          }
          spent += c;
        }
        cost = spent;
      }
    }
    if (chosen)
      *chosen = move;
    e = {p, move, uint8_t(target), uint8_t(cost == absent ? cap : 0),
         uint8_t(cost == absent ? 0 : cost)};
    return cost;
  }
  U emit(std::ostream &out, Position p, U size) {
    bool attack = p.side == target;
    Move best{};
    if (solve(p, size, &best) != size)
      throw std::logic_error("witness");
    out << "{\"outcome\":\"" << (attack ? "win" : "loss")
        << "\",\"children\":[";
    auto l = legal(p);
    U used = 1;
    int count = size == 1 ? 0 : attack ? 1 : l.count;
    for (int i = 0; i < count; i++) {
      auto m = attack ? best : l.items[i];
      if (i)
        out << ',';
      out << "{\"move\":\"" << char('a' + m.from % 8) << char('1' + m.from / 8)
          << char('a' + m.to % 8) << char('1' + m.to / 8);
      if (m.promotion)
        out << " pnbrqk"[m.promotion];
      out << "\",\"proof\":";
      auto q = play(p, m);
      U child = solve(q, size - used);
      if (child > size - used)
        throw std::logic_error("missing child");
      used += emit(out, q, child);
      out << '}';
    }
    out << "]}";
    if (used != size)
      throw std::logic_error("size mismatch");
    return used;
  }
};
int main(int argc, char **argv) try {
  static_assert(sizeof(Position) == 66);
  if (argc != 3)
    throw std::runtime_error("relax bound directory < input.tsv");
  U cap = std::stoul(argv[1]);
  if (!cap || cap > 128)
    throw std::runtime_error("bound");
  Search s;
  std::string line;
  std::cout << "key,minimum_or_zero,calls,hits,elapsed_us\n";
  while (std::getline(std::cin, line)) {
    auto pos = line.find('\t');
    if (pos == std::string::npos)
      throw std::runtime_error("input");
    auto id = line.substr(0, pos);
    if (id.empty() ||
        id.find_first_not_of("abcdefgh12345678") != std::string::npos)
      throw std::runtime_error("invalid key");
    auto p = parse(line.substr(pos + 1));
    s.target = p.side;
    s.calls = s.hits = 0;
    auto t = std::chrono::steady_clock::now();
    auto result = s.solve(p, cap);
    if (result != absent) {
      std::ofstream out(std::string(argv[2]) + "/" + id + ".json");
      s.emit(out, p, result);
      out << '\n';
      out.close();
      if (!out)
        throw std::runtime_error("write");
    }
    auto us = std::chrono::duration_cast<std::chrono::microseconds>(
                  std::chrono::steady_clock::now() - t)
                  .count();
    std::cout << id << ',' << (result == absent ? 0 : result) << ',' << s.calls
              << ',' << s.hits << ',' << us << std::endl;
  }
} catch (const std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
