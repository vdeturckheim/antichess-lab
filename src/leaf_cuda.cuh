#pragma once
#include "leaf_key.hpp"
#include <fstream>
#define main leaf_replay_cli
#include "../tests/replay.cpp"
#undef main
namespace anti {
inline std::vector<Leaf> archive;
inline std::string shards;
__device__ const Leaf *deviceArchive;
__device__ __constant__ bool allowQuietLeaves;
inline void loadLeaves() {
  bool quiet = getenv("LEAF_QUIET") != nullptr;
  check(cudaMemcpyToSymbol(allowQuietLeaves, &quiet, sizeof(quiet)));
  auto file = getenv("LEAF_INDEX"), dir = getenv("LEAF_SHARDS");
  if (!file || !dir) throw std::runtime_error("missing leaf paths");
  shards = dir;
  archive.resize(leafSlots);
  size_t bytes = archive.size()*sizeof(Leaf);
  std::ifstream in(file, std::ios::binary);
  if (!in.read((char*)archive.data(), bytes) || in.peek()!=EOF)
    throw std::runtime_error("wrong leaf index size");
  Leaf *ptr;
  check(cudaMalloc(&ptr, bytes));
  check(cudaMemcpy(ptr, archive.data(), bytes, cudaMemcpyHostToDevice));
  check(cudaMemcpyToSymbol(deviceArchive, &ptr, sizeof(ptr)));
}
__device__ inline bool findLeaf(const Board &b, Node &node) {
  int n = __popcll(b.side[0] | b.side[1]);
  if (n < 4 || n > 6) return false;
  Bits k = leafKey(b);
  unsigned i = leafHash(k, b.turn);
  for (int probe=0; probe<1024; ++probe, i=(i+1)%leafSlots) {
    const Leaf &s = deviceArchive[i];
    if (!s.sign) break;
    if (s.key == k && s.turn == b.turn) {
      node.first = i+1;
      node.count = 0;
      terminal(node, s.sign > 0 ? 0 : -1);
      return true;
    }
  }
  return false;
}
// Never trust a clock-independent hit. Replay with the actual ancestors.
inline bool appendLeaf(unsigned i, Position p, int clock,
                       const std::vector<Position> &path, bool win, std::ostream &out) {
  if (i >= archive.size()) return false;
  auto s = archive[i];
  if (s.turn != p.side || s.key != leafKey(Board(p)) || s.sign != (win?1:-1)
      || s.shard >= 4 || s.bytes > (64u<<20)) return false;
  std::ifstream in(shards+"/"+std::to_string(s.shard)+"/private/certificates.tsv",
                   std::ios::binary);
  std::string json(s.bytes, ' ');
  if (!in.seekg(s.offset).read(json.data(), s.bytes)) return false;
  Replay replay{json};
  replay.path = path;
  try {
    if (replay.check(p, clock) != win || !replay.json.empty()) return false;
  } catch (const std::runtime_error &) { return false; }
  return bool(out << json);
}
}
