#pragma once
#include "antichess.hpp"
#include <algorithm>
#include <fstream>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>

namespace anti {
// Packed tables keep their original material slots after a capture.
// Read individual entries so the probe also works on memory-limited hosts.
struct Probe {
  int men[4]{}, count = 0, swap = 0;
  std::ifstream data;
  Probe(const std::string &dir, const Position &p) {
    std::vector<int> sides[2];
    for (auto pc : p.squares)
      if (pc) {
        if (kind(pc) == Pawn)
          throw std::runtime_error("pawnless tables only");
        sides[color(pc)].push_back(kind(pc));
      }
    for (auto &v : sides) {
      if (v.empty() || v.size() > 3)
        throw std::runtime_error("expected one to three pieces per player");
      std::sort(v.begin(), v.end());
    }
    if (sides[0].size() == 1 && sides[1].size() == 1)
      sides[0].push_back(sides[0][0]);
    count = int(sides[0].size() + sides[1].size());
    if (count > 4)
      throw std::runtime_error("expected at most four pieces");
    for (swap = 0; swap < 2; ++swap) {
      if (sides[swap].size() < sides[1 ^ swap].size())
        continue;
      std::string name;
      for (int c = 0; c < 2; ++c) {
        if (c)
          name += 'v';
        int j = c;
        for (int k : sides[c ^ swap]) {
          men[j == 4 ? 3 : j] = k | ((c ^ swap) << 3);
          name += " PNBRQK"[k];
          j += 2;
        }
      }
      data.open(dir + "/" + name + ".i16", std::ios::binary | std::ios::ate);
      if (!data)
        continue;
      int bytes = 4;
      for (int i = 0; i < count; ++i)
        bytes *= 65;
      if (data.tellg() != bytes)
        throw std::runtime_error("wrong table length");
      return;
    }
    throw std::runtime_error("material table unavailable");
  }
  int rank(const Position &p) {
    int index = 0, stride = 2, last[16] = {};
    for (int i = 0; i < count; ++i) {
      int s = last[men[i]];
      while (s < 64 && p.squares[s] != men[i])
        ++s;
      s = std::min(64, s);
      last[men[i]] = s + 1;
      index += s * stride;
      stride *= 65;
    }
    data.seekg(2 * (index + (p.side ^ swap)));
    int lo = data.get(), hi = data.get();
    if (!data)
      throw std::runtime_error("cannot read table");
    return lo + 256 * (hi >= 128 ? hi - 256 : hi);
  }
  std::string line(Position p, std::string (*uci)(Move)) {
    std::ostringstream out;
    int r = rank(p);
    if (!r)
      return R"({"outcome":"draw","plies":null,"line":[]})";
    out << "{\"outcome\":\"" << (r > 0 ? "win" : "loss")
        << "\",\"plies\":" << std::abs(r) - 1 << ",\"line\":[";
    bool first = true;
    while (std::abs(r) > 1) {
      auto moves = legal(p);
      int target = r > 0 ? 1 - r : -1 - r;
      int i = 0;
      for (; i < moves.count; ++i) {
        auto q = play(p, moves.items[i]);
        if (rank(q) != target)
          continue;
        if (!first)
          out << ',';
        first = false;
        out << '"' << uci(moves.items[i]) << '"';
        p = q;
        r = target;
        break;
      }
      if (i == moves.count)
        throw std::runtime_error("no optimal successor");
    }
    bool own = false, enemy = false;
    for (auto pc : p.squares)
      if (pc) {
        if (color(pc) == p.side)
          own = true;
        else
          enemy = true;
      }
    if (r == 1 ? (!enemy || (own && legal(p).count)) : enemy)
      throw std::runtime_error("invalid terminal");
    return out.str() + "]}";
  }
};
} // namespace anti
