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
    for (int j = 1; j < count; ++j)
      for (int k = 0; k < j; ++k)
        if (men[j] == men[k] && square[j] < square[k])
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
      board.side[color(men[j])] |= mask;
      board.pieces[kind(piece(j))] |= mask;
    }
    return ordered() && (board.side[0] || board.side[1]);
  }
  HD int child(int turn, Move move) const {
    Layout q = *this;
    for (int j = 0; j < count; ++j) {
      int s = square[j];
      q.square[j] = s == move.from ? move.to : s == move.to ? 64 : s;
      for (int k = 0; k < j; ++k)
        if (men[j] == men[k] && q.square[j] < q.square[k]) {
          int tmp = q.square[j];
          q.square[j] = q.square[k];
          q.square[k] = tmp;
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
                 const Tables &lookup, int round, const Rank *cut = nullptr) {
  if (prev[index])
    return prev[index];
  Board b{};

  if (!layout.decode(index, b))
    return 0;
  // Three queens can exceed the 64-move inline buffer.
  MoveBuffer<81> moves;
  expand(b, lookup, moves);
  if (moves.count <= 0)
    return moves.count < 0 ? -1 : 1;
  // In the reset search a mandatory capture ends the quiet interval.
  if (cut && (b.side[1 - b.turn] & bit(moves.moves[0].to)))
    return (cut[index] > 0) - (cut[index] < 0);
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
                      const Tables *lookup, int round, int *changed,
                      const Rank *cut = nullptr) {
  int i = blockIdx.x * blockDim.x + threadIdx.x;
  if (i >= size)
    return;
  next[i] = evaluate(i, layout, prev, *lookup, round, cut);
  unsigned active = __activemask();
  if (__any_sync(active, next[i] != prev[i]) &&
      threadIdx.x % 32 == __ffs(active) - 1)
    atomicExch(changed, 1);
}
// Independent square-array generation and successor encoding. Distances
// must decrease on the winning strategy, including every losing reply.
void verify(const std::vector<Rank> &result, Layout layout,
            const Rank *cut = nullptr) {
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
          auto end = q.squares + 64;
          auto it = std::find(q.squares, end, l.piece(k));
          for (int z = 0; z < k && it != end; ++z)
            if (l.piece(z) == l.piece(k))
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
    if (cut) {
      if (moves.count && p.squares[moves.items[0].to])
        expected = (expected > 0) - (expected < 0);
      errors +=
          ((result[i] > 0) - (result[i] < 0)) != ((cut[i] > 0) - (cut[i] < 0));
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
#if __BYTE_ORDER__ == __ORDER_LITTLE_ENDIAN__
  data.write(reinterpret_cast<const char *>(ranks.data()),
             ranks.size() * sizeof(Rank));
#else
  for (auto r : ranks) {
    data.put(char(unsigned(r) & 255));
    data.put(char((unsigned(r) >> 8) & 255));
  }
#endif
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
    for (int j = 1; j < layout.count; ++j) {
      int copies = 1;
      for (int k = 0; k < j; ++k)
        copies += layout.men[j] == layout.men[k];
      total /= copies;
    }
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
  bool gpuOnly = trials < 0;
  std::vector<Rank> cpu(gpuOnly ? 0 : size), scratch(cpu.size()), gpu(size);
  Rank *prev, *next;
  int *dirty;
  Tables *lookup;
  size_t bytes = size * sizeof(Rank);
  check(cudaMalloc(&prev, bytes));
  check(cudaMalloc(&next, bytes));
  check(cudaMalloc(&dirty, sizeof(int)));
  check(cudaMalloc(&lookup, sizeof(Tables)));
  check(cudaMemcpy(lookup, &tables, sizeof(Tables), cudaMemcpyHostToDevice));
  for (int trial = 0; trial <= std::max(0, trials); trial++) {
    for (int lane = gpuOnly ? 1 : 0; lane < 2; lane++) {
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
    if (!gpuOnly && cpu != gpu)
      throw std::runtime_error("backend mismatch");
  }
  verify(gpu, layout);
  if (trials == -2) {
    Rank *cut;
    check(cudaMalloc(&cut, bytes));
    check(cudaMemcpy(cut, gpu.data(), bytes, cudaMemcpyHostToDevice));
    check(cudaMemset(prev, 0, bytes));
    int changed = 1;
    for (int r = 1; changed; ++r) {
      if (r >= 32767)
        throw std::runtime_error("rank overflow");
      check(cudaMemset(dirty, 0, sizeof(int)));
      sweep<<<(size + 255) / 256, 256>>>(size, layout, prev, next, lookup, r,
                                         dirty, cut);
      check(cudaGetLastError());
      check(cudaMemcpy(&changed, dirty, sizeof(int), cudaMemcpyDeviceToHost));
      std::swap(prev, next);
    }
    std::vector<Rank> quiet(size);
    check(cudaMemcpy(quiet.data(), prev, bytes, cudaMemcpyDeviceToHost));
    cudaFree(cut);
    verify(quiet, layout, gpu.data());
    for (int turn = 0; turn < 2; ++turn) {
      int peak = -1, example = -1, win = 0, loss = 0;
      for (int i = turn; i < size; i += 2) {
        if (!quiet[i])
          continue;
        Board b{};
        Layout l = layout;
        if (!l.decode(i, b) ||
            std::find(l.square, l.square + 4, 64) != l.square + 4)
          continue;
        int span = std::abs(quiet[i]) - 1;
        if (span > peak) {
          peak = span;
          example = i;
        }
        win += span >= 100 && quiet[i] > 0;
        loss += span >= 100 && quiet[i] < 0;
      }
      *csv << name << "," << (turn ? "b" : "w") << "," << peak << "," << win
           << "," << loss << ",";
      if (example >= 0)
        *csv << fen(layout, example);
      *csv << std::endl;
    }
  } else if (csv)
    save(gpu, layout, name, dir, *csv);
  cudaFree(prev);
  cudaFree(next);
  cudaFree(lookup);
  cudaFree(dirty);
}
int main(int argc, char **argv) {
  if (argc >= 3 &&
      (std::string(argv[1]) == "atlas" || std::string(argv[1]) == "census" ||
       std::string(argv[1]) == "quiet")) {
    std::string dir = argv[2];
    std::filesystem::create_directories(dir);
    std::ofstream csv;
    csv.exceptions(std::ios::failbit | std::ios::badbit);
    bool quiet = std::string(argv[1]) == "quiet";
    if (quiet && argc == 3)
      throw std::runtime_error("quiet requires four-piece class names");
    csv.open(dir + (quiet ? "/quiet.csv" : "/atlas.csv"));
    if (quiet)
      csv << "material,turn,max_quiet_plies,wins_ge100,losses_ge100,fen\n";
    else
      csv << "material,turn,wins,draws,losses,max_plies,example_result,fen\n";
    std::string letters = " PNBRQK";
    if (argc > 3) {
      for (int i = 3; i < argc; ++i) {
        std::string n = argv[i];
        auto split = n.find('v');
        if (n.size() != 5 || (split != 2 && split != 3))
          throw std::runtime_error("expected XXvYY or XXXvY");
        Layout l{4};
        for (int j = 0; j < 4; ++j) {
          int pos = split == 2 ? (j % 2) * 3 + j / 2
                               : (j == 1   ? 4
                                  : j == 0 ? 0
                                           : j - 1);
          auto k = letters.find(n[pos]);
          if (k < Knight || k > King)
            throw std::runtime_error("expected NBRQK");
          l.men[j] = int(k) | ((pos > int(split)) * 8);
          for (int z = 0; z < j; ++z)
            if (color(l.men[j]) == color(l.men[z]) && l.men[j] < l.men[z])
              throw std::runtime_error("use NBRQK order");
        }
        build(l,
              quiet                              ? -2
              : std::string(argv[1]) == "census" ? -1
                                                 : 0,
              n, dir, &csv);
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
