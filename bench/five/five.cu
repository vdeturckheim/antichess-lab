// Exact unclocked distance to termination for pawnless antichess.
// Rotate a distinguished piece into a ten-square triangle. Ties on
// the diagonal retain both reflected placements. Captures keep their slot.
#include "../../src/board.hpp"
#include <algorithm>
#include <chrono>
#ifdef __CUDACC__
#include <cuda_runtime.h>
#endif
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>
using namespace anti;
using Rank = short;
using Clock = std::chrono::steady_clock;
#ifdef __CUDACC__
void check(cudaError_t e) {
  if (e != cudaSuccess)
    throw std::runtime_error(cudaGetErrorString(e));
}
#endif
struct Five {
  int count = 0;
  int men[5]{}, sq[5]{};
  HD static int flip(int s, int mask) {
    if (s == 64)
      return 64;
    s ^= mask & 63;
    return mask & 64 ? ((s % 8) * 8 + s / 8) : s;
  }
  HD bool decode(int id, Board &b) {
    b.turn = id & 1;
    b.ep = -1;
    id >>= 1;
    for (int j = 1; j < count; ++j) {
      sq[j] = id % 65;
      id /= 65;
    }
    constexpr int triangle[] = {0, 1, 2, 3, 9, 10, 11, 18, 19, 27, 64};
    sq[0] = triangle[id];
    for (int i = 0; i < count; ++i) {
      int s = sq[i];
      for (int j = 1; j < i; j++)
        if (men[i] == men[j] && sq[i] < sq[j])
          return false;
      if (s == 64)
        continue;
      if ((b.side[0] | b.side[1]) & bit(s))
        return false;
      b.side[color(men[i])] |= bit(s);
      b.pieces[kind(men[i])] |= bit(s);
    }
    return b.side[0] || b.side[1];
  }
  HD int child(Move m, int turn) const {
    int at = sq[0] == m.from ? m.to : sq[0] == m.to ? 64 : sq[0];
    int mask = 0, idx = 10;
    if (at != 64) {
      int x = at & 7, y = at >> 3;
      if (x >= 4) {
        mask |= 7;
        x = 7 - x;
      }
      if (y >= 4) {
        mask |= 56;
        y = 7 - y;
      }
      if (y > x) {
        mask |= 64;
        int t = x;
        x = y;
        y = t;
      }
      idx = y * (9 - y) / 2 + x - y;
    }
    int q[5];
    for (int i = 1; i < count; i++) {
      int s = sq[i] == m.from ? m.to : sq[i] == m.to ? 64 : sq[i];
      q[i] = flip(s, mask);
      for (int j = 1; j < i; j++)
        if (men[i] == men[j] && q[i] < q[j]) {
          int t = q[j];
          q[j] = q[i];
          q[i] = t;
        }
    }
    for (int i = count - 1; i > 0; i--)
      idx = idx * 65 + q[i];
    return 2 * idx + 1 - turn;
  }
};
#ifdef __CUDACC__
__global__ void step(Five f, const Tables *tab, int size, const Rank *prev,
                     Rank *next, int round, int *dirty) {
  int i = blockIdx.x * blockDim.x + threadIdx.x;
  if (i >= size)
    return;
  Rank value = prev[i];
  if (value) {
    next[i] = value;
    return;
  }
  Board b{};
  if (!f.decode(i, b)) {
    next[i] = 0;
    return;
  }
  MoveBuffer<108> l;
  expand(b, *tab, l);
  if (l.count <= 0)
    value = l.count < 0 ? -1 : 1;
  else {
    bool all = true;
    for (int j = 0; j < l.count; j++) {
      Rank r = prev[f.child(l.moves[j], b.turn)];
      if (r < 0) {
        value = round;
        break;
      }
      if (!r)
        all = false;
    }
    if (!value && all)
      value = -round;
  }
  next[i] = value;
  if (value)
    atomicExch(dirty, 1);
}
#endif
// Reference map built independently by enumerating all eight orientations
// and choosing the first one with the anchor in the triangle.
unsigned char maps[65][65];
int bucket[65];
void init() {
  for (int a = 0; a <= 64; a++) {
    for (int k = 0; k < 8; k++) {
      auto transform = [k](int s) {
        if (s == 64)
          return 64;
        int file = s % 8, rank = s / 8;
        if (k & 1)
          file = 7 - file;
        if (k & 2)
          rank = 7 - rank;
        if (k & 4)
          std::swap(rank, file);
        return file + 8 * rank;
      };
      int b = transform(a);
      if (b == 64 || (b % 8 < 4 && b / 8 <= b % 8)) {
        int n = 0;
        for (int r = 0; r < 4; r++)
          for (int c = r; c < 4; c++)
            n += (8 * r + c < b);
        bucket[a] = n;
        for (int s = 0; s <= 64; s++)
          maps[a][s] = transform(s);
        break;
      }
    }
  }
}
int refChild(const Five &f, Move m, int side) {
  int p[5];
  for (int j = 0; j < f.count; j++) {
    p[j] = f.sq[j];
    if (p[j] == m.to)
      p[j] = 64;
    if (f.sq[j] == m.from)
      p[j] = m.to;
  }
  int id = bucket[p[0]];
  for (int i = 1; i < f.count; i++) {
    p[i] = maps[p[0]][p[i]];
    for (int j = i; j > 1 && f.men[j] == f.men[j - 1] && p[j] < p[j - 1]; --j)
      std::swap(p[j], p[j - 1]);
  }
  for (int j = f.count - 1; j >= 1; --j)
    id = id * 65 + p[j];
  return 2 * id + 1 - side;
}
std::string fen(Five f, int i) {
  Board b{};
  f.decode(i, b);
  std::string text;
  for (int r = 7; r >= 0; r--) {
    int empty = 0;
    for (int c = 0; c < 8; c++) {
      int pc = 0;
      for (int j = 0; j < f.count; j++)
        if (f.sq[j] == 8 * r + c)
          pc = f.men[j];
      if (!pc) {
        empty++;
        continue;
      }
      if (empty)
        text += char('0' + empty);
      empty = 0;
      text += " PNBRQK  pnbrqk"[pc];
    }
    if (empty)
      text += char('0' + empty);
    if (r)
      text += '/';
  }
  return text + (b.turn ? " b" : " w") + " - - 0 1";
}
void verify(Five layout, const std::vector<Rank> &v, std::string name) {
  long long hist[6]{}, errors = 0, checked = 0;
  int maxid[2] = {-1, -1};
  init();
#pragma omp parallel reduction(+ : hist[ : 6], errors, checked)
  {
    int examples[2] = {-1, -1};
#pragma omp for schedule(dynamic, 8192)
    for (int i = 0; i < int(v.size()); i++) {
      Five f = layout;
      Board b{};
      if (!f.decode(i, b)) {
        errors += v[i] != 0;
        continue;
      }
      checked++;
      Position p{};
      p.side = i % 2;
      bool full = true, enemy = false;
      for (int j = 0; j < f.count; j++) {
        if (f.sq[j] == 64) {
          full = false;
          continue;
        }
        p.squares[f.sq[j]] = f.men[j];
        enemy |= color(f.men[j]) != p.side;
      }
      auto l = legal(p);
      int want = 0;
      if (!enemy)
        want = -1;
      else if (!l.count)
        want = 1;
      else {
        int best = 32767, worst = 0;
        bool draw = false;
        for (int j = 0; j < l.count; j++) {
          int r = v[refChild(f, l.items[j], p.side)];
          if (r < 0)
            best = std::min(best, -r);
          else if (!r)
            draw = true;
          else
            worst = std::max(worst, r);
        }
        if (best < 32767)
          want = best + 1;
        else if (!draw)
          want = -worst - 1;
      }
      errors += v[i] != want;
      if (!full)
        continue;
      int s = f.sq[0];
      hist[3 * p.side + 1 + (want > 0) - (want < 0)] += s % 8 == s / 8 ? 4 : 8;
      int &old = examples[p.side];
      if (old < 0 || std::abs(want) > std::abs(int(v[old])) ||
          (std::abs(want) == std::abs(int(v[old])) && i < old))
        old = i;
    }
#pragma omp critical
    for (int t = 0; t < 2; t++) {
      int i = examples[t], &old = maxid[t];
      if (i >= 0 && (old < 0 || std::abs(v[i]) > std::abs(v[old]) ||
                     (std::abs(v[i]) == std::abs(v[old]) && i < old)))
        old = i;
    }
  }
  if (errors)
    throw std::runtime_error("Bellman violations: " + std::to_string(errors));
  long long total = 1;
  for (int j = 0; j < layout.count; j++)
    total *= 64 - j;
  for (int i = 1; i < layout.count; i++) {
    int n = 1;
    for (int j = 1; j < i; j++)
      n += layout.men[i] == layout.men[j];
    total /= n;
  }
  for (int t = 0; t < 2; t++) {
    auto h = hist + 3 * t;
    if (h[0] + h[1] + h[2] != total)
      throw std::runtime_error("bad orbit total");
    // With no singleton (e.g. NNNvBB), label one black piece.
    // Every full placement has the same number of label assignments.
    int labels =
        std::count(layout.men, layout.men + layout.count, layout.men[0]);
    for (int j = 0; j < 3; j++) {
      if (h[j] % labels)
        throw std::runtime_error("bad label multiplicity");
      h[j] /= labels;
    }
    int id = maxid[t];
    std::cout << name << "," << (t ? "b" : "w") << "," << h[2] << "," << h[1]
              << "," << h[0] << "," << std::abs(int(v[id])) - 1 << ","
              << (v[id] > 0 ? "win" : "loss") << "," << fen(layout, id)
              << std::endl;
  }
  std::cerr << "checked=" << checked << " ";
}
Five material(const std::string &name) {
  std::string pieces = "  NBRQK";
  int side = 0;
  Five f;
  for (char c : name) {
    if (c == 'v' && !side) {
      side = 8;
      continue;
    }
    auto m = pieces.find(c);
    if (m >= 7 || m < 2 || f.count == 5)
      throw std::runtime_error("material");
    f.men[f.count++] = side | int(m);
  }
  if (!side || f.count < 2 || f.men[0] >= 8 || f.men[f.count - 1] < 8)
    throw std::runtime_error("missing side");
  int anchor = -1;
  for (int i = f.count - 1; i >= 0; i--)
    if (std::count(f.men, f.men + f.count, f.men[i]) == 1) {
      anchor = i;
      break;
    }
  if (anchor < 0)
    anchor =
        f.count - 1; // Label one copy, removing its multiplicity in the census.
  std::swap(f.men[0], f.men[anchor]);
  std::sort(f.men + 1, f.men + f.count);
  return f;
}
#ifdef __CUDACC__
int main(int argc, char **argv) try {
  if (argc != 2 && argc != 3)
    throw std::runtime_error("usage: five MATERIAL [binary]");
  std::string name(argv[1]);
  Five f = material(name);
  int size = 22;
  for (int i = 1; i < f.count; i++)
    size *= 65;
  size_t bytes = size * sizeof(Rank);
  std::vector<Rank> result(size);
  Rank *a, *b;
  Tables *lookup;
  int *dirty;
  check(cudaMalloc(&a, bytes));
  check(cudaMalloc(&b, bytes));
  check(cudaMalloc(&lookup, sizeof(Tables)));
  check(cudaMalloc(&dirty, 4));
  check(cudaMemcpy(lookup, &tables, sizeof(Tables), cudaMemcpyHostToDevice));
  auto start = Clock::now();
  check(cudaMemset(a, 0, bytes));
  int r = 0, modified = 1;
  while (modified) {
    if (++r > 32766)
      throw std::runtime_error("rank overflow");
    check(cudaMemset(dirty, 0, 4));
    step<<<(size + 255) / 256, 256>>>(f, lookup, size, a, b, r, dirty);
    check(cudaGetLastError());
    check(cudaMemcpy(&modified, dirty, 4, cudaMemcpyDeviceToHost));
    std::swap(a, b);
  }
  check(cudaMemcpy(result.data(), a, bytes, cudaMemcpyDeviceToHost));
  auto solved = Clock::now();
  std::cerr << name << " rounds=" << r << " gpu_s="
            << std::chrono::duration<double>(solved - start).count() << " "
            << std::flush;
  verify(f, result, name);
  std::cerr << "cpu_verify_s="
            << std::chrono::duration<double>(Clock::now() - solved).count()
            << std::endl;
  if (argc == 3) {
    std::ofstream file(argv[2], std::ios::binary);
    file.write(reinterpret_cast<char *>(result.data()), bytes);
    file.close();
    if (!file)
      throw std::runtime_error("write table");
  }
  return 0;
} catch (std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
#endif
