// Minimum first capture deadline for White wins in NBKvK, without
// symmetry reduction. Build from the public unclocked Atlas ranks.
#include "../../src/board.hpp"
#include "../../src/fen.hpp"
#include <algorithm>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>
using namespace anti;
constexpr int N = 2 * 65 * 65 * 65 * 65;
std::vector<int16_t> dtm(N);
std::vector<uint8_t> distanceToCapture(N), todo(N);
Position board(int id) {
  Position p{};
  p.side = id % 2;
  id /= 2;
  for (int x : {int(Knight), 8 + King, int(Bishop), int(King)}) {
    p.squares[id % 65] = x;
    id /= 65;
  }
  return p;
}
int next(int id, const Position &p, Move m) {
  int n = p.squares[m.from];
  int factor = n == Knight   ? 1
               : n == King   ? 65 * 65 * 65
               : n == Bishop ? 65 * 65
                             : 65;
  return (id ^ 1) + 2 * factor * (m.to - m.from);
}
bool win(int i) { return (i % 2 ? -dtm[i] : dtm[i]) > 0; }
std::vector<int> positions;
void build() {
  std::vector<int> offsets(N + 2), queue;
  int blackMax = 0;
  for (int a = 0; a < 64; a++)
    for (int b = 0; b < 64; b++)
      if (a != b)
        for (int c = 0; c < 64; c++)
          if (a != c && b != c)
            for (int d = 0; d < 64; d++)
              if (a != d && b != d && c != d)
                for (int t : {0, 1}) {
                  int id = 2 * (d + 65 * (c + 65 * (b + 65 * a))) + t;
                  if (!win(id)) {
                    blackMax = std::max(blackMax, std::abs(dtm[id]) - 1);
                    continue;
                  }
                  positions.push_back(id);
                  auto p = board(id);
                  auto ml = legal(p);
                  if (!ml.count)
                    throw std::runtime_error("stalemate");
                  if (p.squares[ml.items[0].to]) {
                    if (!t)
                      throw std::runtime_error(
                          "invalid win by taking the last man");
                    distanceToCapture[id] = 1;
                    queue.push_back(id);
                    continue;
                  }
                  todo[id] = t ? ml.count : 1;
                  for (int j = 0; j < ml.count; j++) {
                    int child = next(id, p, ml.items[j]);
                    if (win(child))
                      ++offsets[child + 1];
                    else if (t)
                      throw std::runtime_error("non-winning reply");
                  }
                }
  if (blackMax > 144)
    throw std::runtime_error("Black needs verification");
  std::cerr << "NBKvK Black max=" << blackMax << "\n";
  for (int i = 1; i <= N; i++)
    offsets[i] += offsets[i - 1];
  std::vector<int> edges(offsets[N]);
  for (int id : positions)
    if (todo[id]) {
      auto p = board(id);
      auto ml = legal(p);
      for (int j = 0; j < ml.count; j++) {
        int child = next(id, p, ml.items[j]);
        if (win(child))
          edges[--offsets[child + 1]] = id;
      }
    }
  for (size_t k = 0; k < queue.size(); k++) {
    int child = queue[k];
    for (int j = offsets[child + 1]; j < offsets[child + 2]; j++) {
      int parent = edges[j];
      if (todo[parent] && !--todo[parent]) {
        distanceToCapture[parent] = distanceToCapture[child] + 1;
        queue.push_back(parent);
      }
    }
  }
  if (positions.size() != 6810144 || queue.size() != positions.size())
    throw std::runtime_error("incomplete attractor");
  std::cerr << positions.size() << " states " << edges.size()
            << " quiet edges\n";
}
// Reconstruct the child ID from bitboards including all captures.
// Independent move generator, independent of the queue and slot deltas.
int encode(const Board &b) {
  auto at = [](Bits v) { return v ? low(v) : 64; };
  return b.turn + 2 * (at(b.pieces[Knight]) +
                       65 * (at(b.side[1]) +
                             65 * (at(b.pieces[Bishop]) +
                                   65 * at(b.pieces[King] & b.side[0]))));
}
void verify() {
  Tables tab;
  for (int u : positions) {
    Board b(board(u));
    Expansion ml;
    expand(b, tab, ml);
    if (ml.count <= 0 || ml.count > 64 || encode(b) != u)
      throw std::runtime_error("bad board");
    int target = b.turn ? 0 : 999;
    for (int i = 0; i < ml.count; i++) {
      auto m = ml.moves[i];
      int child = encode(b.after(m));
      if (!win(child)) {
        if (b.turn)
          throw std::runtime_error("non-winning defense");
        continue;
      }
      bool cap = b.side[1 - b.turn] & bit(m.to);
      int v = cap ? 1 : 1 + distanceToCapture[child];
      if (!cap && v == 1)
        throw std::runtime_error("unranked");
      target = b.turn ? std::max(target, v) : std::min(target, v);
    }
    if (target != distanceToCapture[u])
      throw std::runtime_error("first capture Bellman");
  }
}
std::string fen(const Position &p) {
  std::string s;
  for (int r = 7; r >= 0; r--) {
    int empty = 0;
    for (int i = r * 8; i < 8 * r + 8; i++) {
      if (p.squares[i]) {
        if (empty)
          s += std::to_string(empty);
        s += " PNBRQK  pnbrqk"[p.squares[i]];
        empty = 0;
      } else
        ++empty;
    }
    if (empty)
      s += std::to_string(empty);
    if (r)
      s += "/";
  }
  return s + (p.side ? " b" : " w") + " - - 0 1";
}
std::string uci(Move m) {
  return std::string{char('a' + m.from % 8), char('1' + m.from / 8),
                     char('a' + m.to % 8), char('1' + m.to / 8)};
}
bool representative(int u) {
  for (int t = 1; t < 8; t++) {
    int v = 0, id = u / 2;
    for (int f = 2; f < N; f *= 65) {
      int s = id % 65;
      id /= 65;
      if (t & 1)
        s ^= 7;
      if (t & 2)
        s ^= 56;
      if (t & 4)
        s = 8 * (s % 8) + s / 8;
      v += s * f;
    }
    if (distanceToCapture[v] != 144 || v == u)
      throw std::runtime_error("symmetry");
    if (v < u)
      return false;
  }
  return true;
}
void witnesses(const std::string &dir) {
  std::ofstream file, trace;
  file.exceptions(std::ios::badbit | std::ios::failbit);
  trace.exceptions(std::ios::badbit | std::ios::failbit);
  file.open(dir + "/threshold-lifts.csv");
  trace.open(dir + "/threshold-first.csv");
  file << "fen,forced_move,child_fen,child_dtm\n";
  trace << "example,fen,plies_until_capture,legal_moves,optimal_moves,move,"
           "capture\n";
  int examples = 0, lifts = 0;
  for (int u : positions)
    if (distanceToCapture[u] == 144) {
      auto p = board(u);
      int black = (u / 130) % 65;
      for (int i = 0; i < 64; i++)
        if (!p.squares[i]) {
          auto q = p;
          q.side = 1;
          q.squares[i] = King + 8;
          for (int type = Knight; type <= King; ++type) {
            q.squares[black] = type;
            auto ml = legal(q);
            if (ml.count == 1 && ml.items[0].to == black) {
              if (encode(Board(play(q, ml.items[0]))) != u)
                throw std::runtime_error("bad predecessor");
              file << fen(q) << "," << uci(ml.items[0]) << "," << fen(p) << ","
                   << dtm[u] - 1 << "\n";
              ++lifts;
            }
          }
        }
      if (!representative(u))
        continue;
      int current = u;
      ++examples;
      for (int d = 144; d >= 1; --d) {
        auto q = board(current);
        auto ml = legal(q);
        int best = -1, count = 0;
        for (int i = 0; i < ml.count; i++) {
          auto m = ml.items[i];
          if (bool(q.squares[m.to]) != (d == 1))
            throw std::runtime_error("premature capture");
          if (d > 1 && distanceToCapture[next(current, q, m)] != d - 1)
            continue;
          if (best < 0)
            best = i;
          ++count;
        }
        if (best < 0)
          throw std::runtime_error("missing continuation");
        auto m = ml.items[best];
        trace << examples << "," << fen(q) << "," << d << "," << ml.count << ","
              << count << "," << uci(m) << "," << (d == 1) << "\n";
        if (d > 1)
          current = next(current, q, m);
      }
    }
  if (examples != 5 || lifts != 880)
    throw std::runtime_error("missing examples");
  std::cerr << lifts << " forced lifts\n";
}
int main(int argc, char **argv) {
  if (argc != 3)
    throw std::runtime_error("usage: threshold NBKvK.i16 OUT_DIR");
  std::ifstream f(argv[1], std::ios::binary);
  if (!f.read(reinterpret_cast<char *>(dtm.data()), 2 * N) || f.peek() != EOF)
    throw std::runtime_error("input");
  build();
  verify();
  witnesses(argv[2]);
  std::cout << "capture_ply,positions,atlas_id\n";
  int a[200] = {}, first[200] = {};
  for (int u : positions) {
    int d = distanceToCapture[u];
    if (d > 148 || d >= std::abs(dtm[u]))
      throw std::runtime_error("deadline too large");
    ++a[d];
    if (!first[d])
      first[d] = u;
  }
  for (int d = 1; d <= 148; ++d)
    if (a[d])
      std::cout << d << "," << a[d] << "," << first[d] << "\n";
}
