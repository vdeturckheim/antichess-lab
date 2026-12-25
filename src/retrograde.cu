#include "board.hpp"
#include <algorithm>
#include <chrono>
#include <cuda_runtime.h>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <omp.h>
#include <stdexcept>
#include <string>
#include <vector>
using namespace anti;
using Clock = std::chrono::steady_clock;
using Rank = short;
void check(cudaError_t status) {
  if (status != cudaSuccess)
    throw std::runtime_error(cudaGetErrorString(status));
}
struct Layout {
  int count;
  int square[4]{};
  int men[4]{Rook, Bishop | 8, Knight, King | 8};
  HD int piece(int i) const { return men[i]; }
  HD bool ordered() const {
    for (int j = 2; j < count; ++j)
      if (men[j] == men[j - 2] && square[j] < square[j - 2])
        return false;
    return true;
  }
  HD bool decode(int index, Board &board) {
    board.turn = index % 2;
    board.ep = -1;
    index /= 2;
    for (int j = 0; j < count; j++) {
      int s = index % 65;
      index /= 65;
      square[j] = s;
      if (s == 64)
        continue;
      Bits mask = bit(s);
      if ((board.side[0] | board.side[1]) & mask)
        return false;
      board.side[j % 2] |= mask;
      board.pieces[kind(piece(j))] |= mask;
    }
    return ordered() && (board.side[0] || board.side[1]);
  }
  HD int child(int turn, Move move) const {
    Layout q = *this;
    for (int j = 0; j < count; ++j) {
      int s = square[j];
      q.square[j] = s == move.from ? move.to : s == move.to ? 64 : s;
      if (j >= 2 && men[j] == men[j - 2] && q.square[j] < q.square[j - 2]) {
        int tmp = q.square[j];
        q.square[j] = q.square[j - 2];
        q.square[j - 2] = tmp;
      }
    }
    int key = 0;
    for (int j = count - 1; j >= 0; --j)
      key = 65 * key + q.square[j];
    return 2 * key + 1 - turn;
  }
};
// Positive means win for the mover, negative means loss. Magnitude is
// plies to a terminal plus one. Unresolved states at the fixed point draw.
HD Rank evaluate(int index, Layout layout, const Rank *prev,
                 const Tables &lookup, int round) {
  if (prev[index])
    return prev[index];
  Board b{};

  if (!layout.decode(index, b))
    return 0;
  Expansion moves;
  expand(b, lookup, moves);
  if (moves.count <= 0)
    return moves.count < 0 ? -1 : 1;
  bool allWin = true;
  for (int j = 0; j < moves.count; j++) {
    Rank child = prev[layout.child(b.turn, moves.moves[j])];
    if (child < 0)
      return round;
    if (!child)
      allWin = false;
  }
  return allWin ? -round : 0;
}
__global__ void sweep(int size, Layout layout, const Rank *prev, Rank *next,
                      const Tables *lookup, int round, int *changed) {
  int i = blockIdx.x * blockDim.x + threadIdx.x;
  if (i >= size)
    return;
  next[i] = evaluate(i, layout, prev, *lookup, round);
  unsigned active = __activemask();
  if (__any_sync(active, next[i] != prev[i]) &&
      threadIdx.x % 32 == __ffs(active) - 1)
    atomicExch(changed, 1);
}
// Independent square-array generation and successor encoding. Distances
// must decrease on the winning strategy, including every losing reply.
void verify(const std::vector<Rank> &result, Layout layout) {
  int pieces = layout.count;
  int wins = 0, losses = 0, draws = 0, errors = 0;
#pragma omp parallel for reduction(+ : wins, losses, draws, errors)
  for (int i = 0; i < int(result.size()); i++) {
    Board board{};
    Layout l = layout;
    if (!l.decode(i, board))
      continue;
    Position p{};
    p.side = board.turn;
    for (int j = 0; j < pieces; j++)
      if (l.square[j] < 64)
        p.squares[l.square[j]] = l.piece(j);
    auto moves = legal(p);
    int expected = 0;
    if (!board.side[1 - p.side])
      expected = -1;
    else if (!moves.count)
      expected = 1;
    else {
      int shortest = 32767, longest = 0;
      bool draw = false;
      for (int j = 0; j < moves.count; j++) {
        auto q = play(p, moves.items[j]);
        int key = 0;
        for (int k = pieces - 1; k >= 0; k--) {
          // Locate the second identical piece independently by scanning past
          // the first.
          auto end = q.squares + 64;
          auto it = std::find(q.squares, end, l.piece(k));
          if (k >= 2 && l.piece(k) == l.piece(k - 2) && it != end)
            it = std::find(it + 1, end, l.piece(k));
          auto sq = it - q.squares;
          key = 65 * key + sq;
        }
        int r = result[2 * key + q.side];
        if (r < 0)
          shortest = std::min(shortest, -r);
        else if (!r)
          draw = true;
        else
          longest = std::max(longest, r);
      }
      if (shortest < 32767)
        expected = shortest + 1;
      else if (!draw)
        expected = -longest - 1;
    }
    errors += expected != result[i];
    wins += expected > 0;
    losses += expected < 0;
    draws += expected == 0;
  }
  if (errors)
    throw std::runtime_error("retrograde verification mismatch");
  std::cout << "verified " << pieces << " pieces wins=" << wins
            << " losses=" << losses << " draws=" << draws << std::endl;
}
std::string fen(Layout l, int index) {
  Board b{};
  if (!l.decode(index, b))
    throw std::runtime_error("invalid example");
  std::string out;
  for (int r = 7; r >= 0; --r) {
    int empty = 0;
    for (int f = 0; f < 8; ++f) {
      int pc = 0;
      for (int j = 0; j < l.count; ++j)
        if (l.square[j] == 8 * r + f)
          pc = l.men[j];
      if (!pc) {
        ++empty;
        continue;
      }
      if (empty)
        out += char('0' + empty);
      empty = 0;
      out += " PNBRQK  pnbrqk"[pc];
    }
    if (empty)
      out += char('0' + empty);
    if (r)
      out += '/';
  }
  return out + (b.turn ? " b" : " w") + " - - 0 1";
}
void save(const std::vector<Rank> &ranks, Layout layout,
          const std::string &name, const std::string &dir, std::ostream &csv) {
  static_assert(sizeof(Rank) == 2);
  std::ofstream data;
  data.exceptions(std::ios::failbit | std::ios::badbit);
  data.open(dir + "/" + name + ".i16", std::ios::binary);
  for (auto r : ranks) {
    data.put(char(unsigned(r) & 255));
    data.put(char((unsigned(r) >> 8) & 255));
  }
  data.close();
  for (int turn = 0; turn < 2; ++turn) {
    int w = 0, d = 0, l = 0, example = -1, depth = -1;
    for (int i = turn; i < int(ranks.size()); i += 2) {
      Board b{};
      if (!layout.decode(i, b))
        continue;
      bool full = true;
      for (int j = 0; j < layout.count; ++j)
        full &= layout.square[j] != 64;
      if (!full)
        continue;
      int r = ranks[i];
      w += r > 0;
      d += r == 0;
      l += r < 0;
      if (std::abs(r) - 1 > depth) {
        depth = std::abs(r) - 1;
        example = i;
      }
    }
    int total = 64 * 63 * 62 * (layout.count == 4 ? 61 : 1);
    for (int j = 2; j < layout.count; ++j)
      if (layout.men[j] == layout.men[j - 2])
        total /= 2;
    if (w + d + l != total)
      throw std::runtime_error("placement count mismatch");
    csv << name << "," << (turn ? "b" : "w") << "," << w << "," << d << "," << l
        << "," << depth << ",";
    if (example >= 0)
      csv << (ranks[example] > 0 ? "win" : "loss") << ","
          << fen(layout, example);
    else
      csv << ",";
    csv << std::endl;
  }
}
void build(Layout layout, int trials, const std::string &name = "",
           const std::string &dir = "", std::ostream *csv = nullptr) {
  int pieces = layout.count;
  int size = pieces == 3 ? 2 * 65 * 65 * 65 : 2 * 65 * 65 * 65 * 65;
  std::vector<Rank> cpu(size), scratch(size), gpu(size);
  Rank *prev, *next;
  int *dirty;
  Tables *lookup;
  size_t bytes = size * sizeof(Rank);
  check(cudaMalloc(&prev, bytes));
  check(cudaMalloc(&next, bytes));
  check(cudaMalloc(&dirty, sizeof(int)));
  check(cudaMalloc(&lookup, sizeof(Tables)));
  check(cudaMemcpy(lookup, &tables, sizeof(Tables), cudaMemcpyHostToDevice));
  for (int trial = 0; trial <= trials; trial++) {
    for (int lane = 0; lane < 2; lane++) {
      bool device = (lane + trial) % 2;
      auto start = Clock::now();
      if (device)
        check(cudaMemset(prev, 0, bytes));
      else
        std::fill(cpu.begin(), cpu.end(), 0);
      int round = 0, changed;
      do {
        if (++round >= 32767)
          throw std::runtime_error("rank overflow");
        changed = 0;
        if (device) {
          check(cudaMemset(dirty, 0, sizeof(int)));
          sweep<<<(size + 255) / 256, 256>>>(size, layout, prev, next, lookup,
                                             round, dirty);
          check(cudaGetLastError());
          check(
              cudaMemcpy(&changed, dirty, sizeof(int), cudaMemcpyDeviceToHost));
          std::swap(prev, next);
        } else {
#pragma omp parallel for schedule(static, 1024) reduction(| : changed)
          for (int i = 0; i < size; i++) {
            scratch[i] = evaluate(i, layout, cpu.data(), tables, round);
            changed |= scratch[i] != cpu[i];
          }
          cpu.swap(scratch);
        }
      } while (changed);
      if (device)
        check(cudaMemcpy(gpu.data(), prev, bytes, cudaMemcpyDeviceToHost));
      double ms =
          std::chrono::duration<double, std::milli>(Clock::now() - start)
              .count();
      std::cout << (name.empty() ? std::to_string(pieces) : name) << ","
                << trial << "," << (device ? "gpu" : "cpu") << "," << round
                << "," << ms << std::endl;
    }
    if (cpu != gpu)
      throw std::runtime_error("backend mismatch");
  }
  verify(gpu, layout);
  if (csv)
    save(gpu, layout, name, dir, *csv);
  cudaFree(prev);
  cudaFree(next);
  cudaFree(lookup);
  cudaFree(dirty);
}
int main(int argc, char **argv) {
  if (argc >= 3 && std::string(argv[1]) == "atlas") {
    std::string dir = argv[2];
    std::filesystem::create_directories(dir);
    std::ofstream csv;
    csv.exceptions(std::ios::failbit | std::ios::badbit);
    csv.open(dir + "/atlas.csv");
    csv << "material,turn,wins,draws,losses,max_plies,example_result,fen\n";
    std::string letters = " PNBRQK";
    if (argc > 3) {
      for (int i = 3; i < argc; ++i) {
        std::string n = argv[i];
        if (n.size() != 5 || n[2] != 'v')
          throw std::runtime_error("expected XXvYY");
        Layout l{4};
        for (int j = 0; j < 4; ++j) {
          auto k = letters.find(n[(j % 2) * 3 + j / 2]);
          if (k < Knight || k > King)
            throw std::runtime_error("expected NBRQK");
          l.men[j] = int(k) | ((j % 2) * 8);
          if (j >= 2 && l.men[j] < l.men[j - 2])
            throw std::runtime_error("use NBRQK order");
        }
        build(l, 0, n, dir, &csv);
      }
      return 0;
    }
    for (int a = Knight; a <= King; ++a)
      for (int b = a; b <= King; ++b)
        for (int c = Knight; c <= King; ++c) {
          std::string name =
              letters.substr(a, 1) + letters[b] + "v" + letters[c];
          build(Layout{3, {}, {a, c | 8, b}}, 0, name, dir, &csv);
        }
    return 0;
  }
  int n = argc > 1 ? std::stoi(argv[1]) : 3;
  if (n != 3 && n != 4)
    return 1;
  build(Layout{n}, 3);
}
