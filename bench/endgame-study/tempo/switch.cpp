// Standalone CPU retrograde. No input, engine headers or board symmetry.
// Solve one to four nonroyal white kings vs a black rook, reconstruct
// canonical signed ranks only for external comparison after solving.
#include <algorithm>
#include <array>
#include <bit>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <vector>
using namespace std;
using U = uint64_t;
unsigned C[65][5];
U around[64], crosses[64];
unsigned index(U men, int rook, int turn) {
  unsigned c = 0, j = 0;
  while (men) {
    c += C[countr_zero(men)][++j];
    men &= men - 1;
  }
  return 2 * (C[64][j] * rook + c) + turn;
}
U one(int i) { return U(1) << i; }
void require(bool x) {
  if (!x)
    throw runtime_error("retrograde invariant");
}
string square(int s) { return {char('a' + s % 8), char('1' + s / 8)}; }
string fen(U men, int rook) {
  string b;
  for (int y = 7; y >= 0; --y) {
    int gap = 0;
    for (int s = 8 * y; s < 8 * y + 8; ++s) {
      if (s != rook && !(men & one(s))) {
        ++gap;
        continue;
      }
      if (gap)
        b += to_string(gap);
      gap = 0;
      b += s == rook ? 'r' : 'K';
    }
    if (gap)
      b += to_string(gap);
    if (y)
      b += '/';
  }
  return b;
}
void solve(const string &out, int n, vector<int16_t> &prev) {
  const unsigned span = C[64][n], slots = 128 * span;
  vector<U> mask(span);
  U subset = one(n) - 1;
  for (auto &m : mask) {
    m = subset;
    U t = subset & -subset, p = t + subset;
    subset = p | (((p ^ subset) >> 2) / t);
  }
  vector<int16_t> value(slots);
  vector<unsigned char> todo(slots);
  array<vector<unsigned>, 256> queue;
  auto put = [&](unsigned i, int r) {
    require(!value[i] && r && abs(r) < queue.size());
    value[i] = r;
    queue[abs(r)].push_back(i);
  };
  for (int rook = 0; rook < 64; ++rook) {
    for (unsigned k = 0; k < span; ++k) {
      U m = mask[k];
      if (m & one(rook))
        continue;
      unsigned i = 2 * (rook * span + k);
      require(index(m, rook, 0) == i);
      if (around[rook] & m)
        put(i, -2);
      else {
        for (U b = m; b; b &= b - 1)
          todo[i] += popcount(around[countr_zero(b)] & ~m);
        require(todo[i] > 0);
      }
      if (!(crosses[rook] & m))
        todo[i + 1] = 14;
      else {
        int fastest = 256, slowest = 0;
        bool draw = false;
        for (int dir : {-8, 8, -1, 1})
          for (int s = rook + dir;
               s >= 0 && s < 64 && (abs(dir) == 8 || s / 8 == rook / 8);
               s += dir) {
            if (!(m & one(s)))
              continue;
            int r = n == 1 ? 1 : prev.at(index(m ^ one(s), s, 0));
            if (r < 0)
              fastest = min(fastest, -r);
            else if (r > 0)
              slowest = max(slowest, r);
            else
              draw = true;
            break;
          }
        if (fastest < 256)
          put(i + 1, fastest + 1);
        else if (!draw) {
          require(slowest > 0);
          put(i + 1, -slowest - 1);
        }
      }
    }
  }
  // Reverse all geometrically possible quiet moves. A live counter at
  // the source ensures the source had no compulsory capture.
  for (int depth = 2; depth < 256; ++depth)
    for (unsigned row : queue[depth]) {
      auto notify = [&](unsigned i) {
        if (!todo[i] || value[i])
          return;
        if (value[row] < 0)
          put(i, depth + 1);
        else if (!--todo[i])
          put(i, -depth - 1);
      };
      U m = mask[row / 2 % span];
      int rook = row / 2 / span;
      if (row % 2) {
        for (U b = m; b; b &= b - 1) {
          int to = countr_zero(b);
          for (U a = around[to] & ~(m | one(rook)); a; a &= a - 1)
            notify(index(m ^ one(to) ^ one(countr_zero(a)), rook, 0));
        }
      } else {
        // If another king lay on this rook ray, the candidate source
        // would also have a capture, and would fail the counter test.
        for (U a = crosses[rook] & ~m; a; a &= a - 1)
          notify(index(m, countr_zero(a), 1));
      }
    }
  string material = string(n, 'K') + "vR";
  ofstream table(out + "/" + material + ".i16", ios::binary);
  table.exceptions(ios::badbit | ios::failbit);
  unsigned peaks = 0, links = 0;
  for (int rook = 0; rook < 64; ++rook) {
    if (rook % 8 < 4 && rook / 8 < 4)
      table.write(
          reinterpret_cast<const char *>(value.data() + 2 * rook * span),
          4 * span);
    if (n < 3)
      continue;
    for (unsigned k = 0; k < span; ++k) {
      auto i = 2 * (rook * span + k);
      int w = value[i], b = value[i + 1];
      if (n == 4) {
        if (min(w, b) >= 49) {
          require(min(w, b) == 49);
          ++peaks;
        }
        continue;
      }
      if (w > -46 || b > -46)
        continue;
      require(max(w, b) == -46);
      ++peaks;
      U m = mask[k];
      require(!(m & (around[rook] | crosses[rook])));
      auto test = [&](U next, int r, int turn, string move) {
        int a = value[index(next, r, 0)], z = value[index(next, r, 1)];
        if (a < 46 || z < 46)
          return;
        bool reversible = turn ? !(next & crosses[r]) : !(next & around[r]);
        if (!reversible)
          return;
        cout << fen(m, rook) << "," << -1 - w << "," << -1 - b << ","
             << (turn ? "b" : "w") << "," << move << "," << fen(next, r) << ","
             << a - 1 << "," << z - 1 << "\n";
        ++links;
      };
      for (U a = m; a; a &= a - 1) {
        int from = countr_zero(a);
        for (U z = around[from] & ~m; z; z &= z - 1) {
          int to = countr_zero(z);
          test(m ^ one(from) ^ one(to), rook, 0, square(from) + square(to));
        }
      }
      for (U a = crosses[rook]; a; a &= a - 1) {
        int to = countr_zero(a);
        test(m, to, 1, square(rook) + square(to));
      }
    }
  }
  if (n == 3) {
    require(peaks == 16);
    cerr << "records=" << peaks << " links=" << links << "\n";
  }
  if (n == 4) {
    require(peaks == 272);
    cerr << "four king mutual wins at depth 48=" << peaks << "\n";
  }
  prev.swap(value);
}
int main(int argc, char **argv) try {
  require(argc == 2);
  for (int i = 0; i <= 64; ++i) {
    C[i][0] = 1;
    for (int j = 1; j <= min(i, 4); ++j)
      C[i][j] = C[i - 1][j] + C[i - 1][j - 1];
  }
  for (int s = 0; s < 64; ++s)
    for (int t = 0; t < 64; ++t)
      if (s != t) {
        int x = abs(s % 8 - t % 8), y = abs(s / 8 - t / 8);
        if (max(x, y) == 1)
          around[s] |= one(t);
        if (!x || !y)
          crosses[s] |= one(t);
      }
  cout << "loss_board,white_loss,black_loss,changed_side,move,win_board,white_"
          "win,black_win\n";
  vector<int16_t> prev;
  for (int n = 1; n <= 4; n++)
    solve(argv[1], n, prev);
} catch (const exception &e) {
  cerr << e.what() << "\n";
  return 1;
}
