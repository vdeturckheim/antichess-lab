#include "src/fen.hpp"
#include "src/leaf_key.hpp"
#include <iostream>
#include <vector>
using namespace anti;
int main() {
  std::vector<Leaf> slots(leafSlots);
  std::string fen;
  int shard, sign;
  Bits offset;
  unsigned bytes, used = 0, longest = 0;
  while (std::cin >> shard) {
    if (std::cin.get() != '\t' || !getline(std::cin, fen, '\t') ||
        !(std::cin >> sign >> offset >> bytes) || shard < 0 || shard >= 4 ||
        (sign != -1 && sign != 1) || !bytes) return 1;
    Board b(parse(fen));
    int n = __builtin_popcountll(b.side[0] | b.side[1]);
    if (n < 4 || n > 6) continue;
    auto key = leafKey(b);
    unsigned i = leafHash(key, b.turn), probes = 1;
    while (slots[i].sign && (slots[i].key != key || slots[i].turn != b.turn)) {
      if (++probes > 1024) return 2;
      i = (i + 1) % leafSlots;
    }
    longest = std::max(longest, probes);
    auto &s = slots[i];
    if (s.sign && s.sign != sign) return 3;
    if (s.sign && s.bytes <= bytes) continue;
    used += !s.sign;
    s = {key, offset, bytes, (signed char)sign, (unsigned char)b.turn,
         (unsigned char)shard, 0};
  }
  if (!std::cin.eof() || !used) return 4;
  std::cerr << used << " keys, max probes " << longest << '\n';
  std::cout.write((char*)slots.data(), slots.size()*sizeof(Leaf));
  return !std::cout;
}
