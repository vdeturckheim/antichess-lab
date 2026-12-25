// Re-count turns independently on CUDA, replay lines via bitboards, check
// every alternative at every printed ply against the corresponding rank.
#include "../../../src/board.hpp"
#include "../../../src/fen.hpp"
#include <algorithm>
#include <array>
#include <bit>
#include <cuda_runtime.h>
#include <fstream>
#include <iostream>
#include <vector>
using namespace std;
using namespace anti;
using U = unsigned long long;
constexpr int bins = 9 + 256;
struct Histogram {
  U counts[bins];
  U earliest[256];
};
__global__ void census(const short2 *raw, int size, U start, Histogram *total) {
  __shared__ unsigned counts[bins], first[256];
  for (int i = threadIdx.x; i < bins; i += blockDim.x)
    counts[i] = 0;
  first[threadIdx.x] = ~0u;
  __syncthreads();
  for (unsigned i = blockIdx.x * blockDim.x + threadIdx.x; i < size;
       i += gridDim.x * blockDim.x) {
    short2 t = raw[i];
    int x = t.x < 0 ? 0 : t.x == 0 ? 1 : 2, y = t.y < 0 ? 0 : t.y == 0 ? 1 : 2;
    atomicAdd(&counts[3 * x + y], 1);
    if (x == y && x != 1) {
      int d = (x == 0 ? -max(int(t.x), int(t.y)) : min(int(t.x), int(t.y))) - 1;
      int bin = d + (x == 0 ? 0 : 128);
      if (d >= 0 && d < 128) {
        atomicAdd(&counts[9 + bin], 1);
        atomicMin(&first[bin], i);
      }
    }
  }
  __syncthreads();
  for (int i = threadIdx.x; i < bins; i += blockDim.x)
    if (counts[i])
      atomicAdd(&total->counts[i], U(counts[i]));
  if (first[threadIdx.x] != ~0u)
    atomicMin(&total->earliest[threadIdx.x], start + 2 * first[threadIdx.x]);
}
void check(bool ok) {
  if (!ok)
    throw runtime_error("verification failed");
}
void api(cudaError_t e) {
  if (e != cudaSuccess)
    throw runtime_error(cudaGetErrorString(e));
}
U choose(int n, int r) {
  if (n < r)
    return 0;
  U z = 1;
  for (int j = 1; j <= r; ++j)
    z = z * (n + 1 - j) / j;
  return z;
}
struct Query {
  U index;
  size_t node, indexInNode;
  bool operator<(const Query &q) const { return index < q.index; }
};
struct Node {
  int wanted;
  vector<int> seen;
};
vector<Node> nodes;
vector<Query> queries[8];
U bindRank(const Board &b, size_t node, int wanted) {
  int s = low(b.side[1]), x = s % 8, y = s / 8;
  auto white = b.side[0];
  if (y >= 4) {
    white = __builtin_bswap64(white);
    y = 7 - y;
  }
  if (x >= 4) {
    Bits r = 0;
    while (white) {
      r |= bit(low(white) ^ 7);
      white &= white - 1;
    }
    white = r;
    x = 7 - x;
  }
  int n = 0;
  U index = 0;
  while (white) {
    index += choose(low(white), ++n);
    white &= white - 1;
  }
  index = 2 * (index + (x + 4 * y) * choose(64, n)) + b.turn;
  auto &v = nodes[node].seen;
  queries[n].push_back({index, node, v.size()});
  v.push_back(wanted);
  return index;
}
void replay(string material, string board, int turn, int expected, int length,
            U id, string moves) {
  Board b(parse(board + (turn ? " b" : " w") + " - - 0 1"));
  string types = " PNBRQK";
  check(popcount(b.side[0]) + 2 == material.size() && popcount(b.side[1]) == 1);
  check((b.side[0] & b.pieces[types.find(material.front())]) == b.side[0]);
  check(b.side[1] & b.pieces[types.find(material.back())]);
  istringstream path(moves);
  int quiet = 0;
  for (int d = length; d >= 1; --d) {
    size_t h = nodes.size();
    nodes.push_back({expected * (d + 1), {}});
    U ix = bindRank(b, h, 0);
    if (d == length)
      check(ix == id + turn);
    string move;
    check(bool(path >> move));
    MoveBuffer<MaxMoves> ml;
    expand(b, tables, ml);
    check(ml.count > 0 && ml.count <= MaxMoves);
    bool found = false;
    Board next;
    for (int i = 0; i < ml.count; ++i) {
      Move m = ml.moves[i];
      Board child = b.after(m);
      string u = {char('a' + m.from % 8), char('1' + m.from / 8),
                  char('a' + m.to % 8), char('1' + m.to / 8)};
      if (!child.side[child.turn])
        nodes[h].seen.push_back(1);
      else
        bindRank(child, h, 0);
      if (move == u) {
        check(!found);
        found = true;
        next = child;
        quiet = b.side[1 - b.turn] & bit(m.to) ? 0 : quiet + 1;
        check(quiet < 100);
      }
    }
    check(found);
    b = next;
    expected = -expected;
  }
  string extra;
  check(!(path >> extra) && expected == 1 && !b.side[b.turn] &&
        b.side[1 - b.turn]);
}
#ifndef TEMPO_LIBRARY
int main(int argc, char **argv) try {
  check(argc == 3);
  string pair = argv[1];
  ifstream file(argv[2]);
  check(bool(file));
  short2 *host, *device;
  Histogram *gpu;
  constexpr U cap = 1 << 23;
  api(cudaMallocHost(&host, 4 * cap));
  api(cudaMalloc(&device, 4 * cap));
  api(cudaMalloc(&gpu, sizeof(Histogram)));
  string text;
  array<array<U, 9>, 8> matrices{};
  struct Peak {
    int d = 0;
    U count = 0, id = 0;
  };
  Peak records[8][2]{};
  for (int n = 1; n <= 7; n++) {
    check(bool(getline(file, text)));
    replace(text.begin(), text.end(), ',', ' ');
    istringstream input(text);
    string name;
    input >> name;
    check(name == string(n, pair[0]) + "v" + pair[1]);
    for (U &cell : matrices[n])
      check(bool(input >> cell));
    for (int g = 0; g < 2; g++) {
      if (!matrices[n][8 * g])
        continue;
      check(bool(getline(file, text)));
      istringstream r(text);
      auto field = [&]() {
        string value;
        check(bool(getline(r, value, ',')));
        return value;
      };
      check(field() == name && field() == (g ? "WW" : "LL"));
      auto &peak = records[n][g];
      peak.d = stoi(field());
      peak.count = stoull(field());
      peak.id = stoull(field());
      string board = field();
      int depth = 999;
      for (int turn = 0; turn < 2; ++turn) {
        int d = stoi(field());
        depth = min(d, depth);
        replay(name, board, turn, g ? 1 : -1, d, peak.id, field());
      }
      check(peak.d == depth);
    }
  }
  check(!getline(file, text));
  for (int n = 1; n <= 7; ++n) {
    auto &q = queries[n];
    sort(q.begin(), q.end());
    size_t at = 0;
    Histogram tally{};
    fill_n(tally.earliest, 256, ~U(0));
    api(cudaMemcpy(gpu, &tally, sizeof(tally), cudaMemcpyHostToDevice));
    U size = 16 * choose(64, n);
    for (U start = 0; start < size; start += cap) {
      U count = min(cap, size - start);
      check(fread(host, 4, count, stdin) == count);
      while (at < q.size() && q[at].index < 2 * (start + count)) {
        auto t = q[at++];
        short2 v = host[t.index / 2 - start];
        nodes[t.node].seen[t.indexInNode] = (t.index & 1) ? v.y : v.x;
      }
      api(cudaMemcpy(device, host, 4 * count, cudaMemcpyHostToDevice));
      census<<<1024, 256>>>(device, int(count), 2 * start, gpu);
      api(cudaGetLastError());
    }
    check(at == q.size());
    api(cudaMemcpy(&tally, gpu, sizeof(tally), cudaMemcpyDeviceToHost));
    U boards = 64 * choose(63, n);
    for (int j = 0; j < 9; ++j) {
      U count = 4 * tally.counts[j];
      if (j == 4)
        count -= 4 * size - boards;
      check(count == matrices[n][j]);
    }
    for (int g = 0; g < 2; ++g) {
      U total = 0;
      auto peak = records[n][g];
      int maxDepth = 0;
      for (int d = 0; d < 128; ++d) {
        int bin = 128 * g + d;
        U count = 4 * tally.counts[9 + bin];
        if (!count)
          continue;
        total += count;
        maxDepth = d;
        cout << string(n, pair[0]) << "v" << pair[1] << "," << (g ? "WW" : "LL")
             << "," << d << "," << count << "," << tally.earliest[bin] << "\n";
      }
      check(total == matrices[n][8 * g]);
      if (total) {
        check(maxDepth == peak.d);
        int k = 128 * g + maxDepth;
        check(peak.count == 4 * tally.counts[9 + k] &&
              peak.id == tally.earliest[k]);
      }
    }
  }
  check(fgetc(stdin) == EOF && !ferror(stdin));
  U edges = 0;
  for (auto &r : nodes) {
    check(r.seen[0] == r.wanted);
    int top = 0;
    for (size_t i = 1; i < r.seen.size(); ++i) {
      int v = r.seen[i];
      ++edges;
      if (r.wanted < 0) {
        check(v > 0);
        top = max(top, v);
      } else if (v < 0 && (!top || -v < top))
        top = -v;
    }
    check(top == abs(r.wanted) - 1);
  }
  cerr << pair << "," << nodes.size() << "," << edges << "\n";
} catch (const exception &e) {
  cerr << e.what() << "\n";
  return 1;
}
#endif
