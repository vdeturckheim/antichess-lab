// Standalone GB10 experiment. Each piece has a unique type, with 64 = captured.
#include "../src/board.hpp"
#include <algorithm>
#include <chrono>
#include <cuda_runtime.h>
#include <iostream>
#include <omp.h>
#include <stdexcept>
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
  int square[4];
  HD int piece(int i) const {
    return i == 0 ? Rook : i == 1 ? (Bishop | 8) : i == 2 ? Knight : (King | 8);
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
    return board.side[0] || board.side[1];
  }
  HD int child(int turn, Move move) const {
    int key = 0;
    for (int j = count - 1; j >= 0; j--) {
      int s = square[j];
      key = 65 * key + (s == move.from ? move.to : s == move.to ? 64 : s);
    }
    return 2 * key + 1 - turn;
  }
};
// Positive means win for the mover, negative means loss. Magnitude is
// plies to a terminal plus one. Unresolved states at the fixed point draw.
HD Rank evaluate(int index, int pieces, const Rank *prev, const Tables &lookup,
                 int round) {
  if (prev[index])
    return prev[index];
  Board b{};
  Layout layout{pieces};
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
__global__ void sweep(int size, int pieces, const Rank *prev, Rank *next,
                      const Tables *lookup, int round, int *changed) {
  int i = blockIdx.x * blockDim.x + threadIdx.x;
  if (i >= size)
    return;
  next[i] = evaluate(i, pieces, prev, *lookup, round);
  if (__any_sync(__activemask(), next[i] != prev[i]) && threadIdx.x % 32 == 0)
    atomicExch(changed, 1);
}
// Independent square-array generation and successor encoding. Distances
// must decrease on the winning strategy, including every losing reply.
void verify(const std::vector<Rank> &result, int pieces) {
  int wins = 0, losses = 0, draws = 0, errors = 0;
#pragma omp parallel for reduction(+ : wins, losses, draws, errors)
  for (int i = 0; i < int(result.size()); i++) {
    Board board{};
    Layout l{pieces};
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
          auto sq =
              std::find(q.squares, q.squares + 64, l.piece(k)) - q.squares;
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
int main(int argc, char **argv) {
  int pieces = argc > 1 ? std::stoi(argv[1]) : 3;
  if (pieces != 3 && pieces != 4)
    return 1;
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
  for (int trial = 0; trial <= 3; trial++) {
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
          sweep<<<(size + 255) / 256, 256>>>(size, pieces, prev, next, lookup,
                                             round, dirty);
          check(cudaGetLastError());
          check(
              cudaMemcpy(&changed, dirty, sizeof(int), cudaMemcpyDeviceToHost));
          std::swap(prev, next);
        } else {
#pragma omp parallel for schedule(static, 1024) reduction(| : changed)
          for (int i = 0; i < size; i++) {
            scratch[i] = evaluate(i, pieces, cpu.data(), tables, round);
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
      std::cout << pieces << "," << trial << "," << (device ? "gpu" : "cpu")
                << "," << round << "," << ms << std::endl;
    }
    if (cpu != gpu)
      throw std::runtime_error("backend mismatch");
  }
  verify(cpu, pieces);
  cudaFree(prev);
  cudaFree(next);
  cudaFree(lookup);
  cudaFree(dirty);
}
