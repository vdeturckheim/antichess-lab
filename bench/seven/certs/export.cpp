// Project a strictly rank-decreasing strategy from homogeneous i16 tables.
// Does not depend on CUDA or the solver. Terminal wins have signed rank +1.
#include "../../../src/fen.hpp"
#include <algorithm>
#include <array>
#include <bit>
#include <cstdint>
#include <fcntl.h>
#include <iostream>
#include <limits>
#include <stdexcept>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>
#include <unordered_map>
#include <unordered_set>
using namespace anti;
using namespace std;
using U = uint64_t;
void require(bool test, const string &why) {
  if (!test)
    throw runtime_error(why);
}
struct Tables {
  U c[65][8]{};
  const int16_t *value[8]{};
  size_t bytes[8]{};
  Tables() {
    static_assert(endian::native == endian::little);
    for (int n = 0; n <= 64; n++) {
      c[n][0] = 1;
      for (int k = 1; k <= min(n, 7); k++)
        c[n][k] = c[n - 1][k - 1] + c[n - 1][k];
    }
  }
  void open_family(const string &dir, const Position &p) {
    int w = 0, b = 0, n = 0;
    for (auto pc : p.squares)
      if (pc) {
        require(kind(pc) >= Knight, "pawnless input required");
        if (color(pc)) {
          require(!b, "one black piece required");
          b = kind(pc);
        } else {
          require(!w || w == kind(pc), "mixed white material");
          w = kind(pc);
          n++;
        }
      }
    require(n >= 1 && n <= 7 && b,
            "expected 1..7 identical White men versus one Black");
    for (int i = 1; i <= n; i++) {
      string file =
          dir + "/" + string(i, " PNBRQK"[w]) + "v" + " PNBRQK"[b] + ".i16";
      int fd = ::open(file.c_str(), O_RDONLY);
      require(fd >= 0, "cannot open " + file);
      struct stat st{};
      bytes[i] = 64 * c[64][i];
      require(fstat(fd, &st) == 0 && U(st.st_size) == bytes[i],
              "wrong size " + file);
      void *addr = mmap(nullptr, bytes[i], PROT_READ, MAP_PRIVATE, fd, 0);
      close(fd);
      require(addr != MAP_FAILED, "cannot map " + file);
      value[i] = static_cast<const int16_t *>(addr);
    }
  }
  ~Tables() {
    for (int i = 1; i <= 7; i++)
      if (value[i])
        munmap(const_cast<int16_t *>(value[i]), bytes[i]);
  }
  struct Probe {
    U key;
    int rank;
  };
  Probe get(const Position &p) const {
    U whites = 0;
    int black = -1;
    for (int i = 0; i < 64; i++)
      if (p.squares[i]) {
        if (color(p.squares[i]))
          black = i;
        else
          whites |= U(1) << i;
      }
    if (!whites || black < 0) {
      require((black < 0) == bool(p.side), "wrong terminal turn");
      return {0, 1};
    }
    int mask = (black & 4 ? 7 : 0) | (black & 32 ? 56 : 0);
    int a = black ^ mask;
    U folded = 0;
    while (whites) {
      folded |= U(1) << (countr_zero(whites) ^ mask);
      whites &= whites - 1;
    }
    int n = 0;
    U offset = 0;
    while (folded) {
      offset += c[countr_zero(folded)][++n];
      folded &= folded - 1;
    }
    U ix = (offset + (a % 8 + 4 * (a / 8)) * c[64][n]) * 2 + p.side;
    int rank = value[n][ix];
    require(abs(rank) <= 32000, "invalid table entry");
    // Preserve orientation for storing and reusing moves.
    return {(U(n) << 48) | (U(mask) << 40) | ix, rank};
  }
} tables;
string uci(Move m) {
  return {char('a' + m.from % 8), char('1' + m.from / 8), char('a' + m.to % 8),
          char('1' + m.to / 8)};
}
struct Plan {
  U size;
  Move pick;
};
unordered_map<U, Plan> plans;
constexpr U overflow = U(1) << 62;
U solve(Position p, U limit) {
  auto [key, r] = tables.get(p);
  if (!key)
    return 1;
  if (auto it = plans.find(key); it != plans.end())
    return it->second.size;
  require(r != 0, "draw requires a different certificate");
  auto l = legal(p);
  Plan best{1, {}};
  if (!l.count)
    require(r == 1, "bad terminal");
  else if (r < 0) {
    int peak = 0;
    for (int i = 0; i < l.count; i++) {
      auto child = play(p, l.items[i]);
      int rank = tables.get(child).rank;
      require(rank > 0 && rank < -r, "invalid loss edge");
      peak = max(peak, rank);
      if (best.size >= limit || limit - best.size <= U(l.count - i))
        return limit;
      best.size += solve(child, limit - best.size);
      if (best.size >= limit)
        return limit;
    }
    require(peak + 1 == -r, "bad loss rank");
  } else {
    best.size = limit;
    bool candidate = false;
    for (int i = 0; i < l.count; i++) {
      auto m = l.items[i];
      auto child = play(p, m);
      if (tables.get(child).rank != 1 - r)
        continue;
      candidate = true;
      if (best.size <= U(r))
        break;
      U cost = 1 + solve(child, best.size - 1);
      if (cost < best.size)
        best = {cost, m};
    }
    require(candidate && r > 1, "missing winning move");
    if (best.size >= limit)
      return limit;
  }
  plans.emplace(key, best);
  return best.size;
}
void emit(Position p, int clock) {
  auto [key, r] = tables.get(p);
  cout << "{\"outcome\":\"" << (r > 0 ? "win" : "loss") << "\",\"children\":[";
  if (key && r != 1) {
    require(clock < 99, "replay clock limit");
    auto l = legal(p);
    int count = r > 0 ? 1 : l.count;
    for (int i = 0; i < count; i++) {
      auto m = r > 0 ? plans.at(key).pick : l.items[i];
      if (i)
        cout << ',';
      cout << "{\"move\":\"" << uci(m) << "\",\"proof\":";
      emit(play(p, m), p.squares[m.to] ? 0 : clock + 1);
      cout << '}';
    }
  }
  cout << "]}";
}
// The DAG stream stores one UCI move per first-seen nonterminal winning
// position. Replay can reconstruct every losing edge in a fixed order.
unordered_set<U> emitted;
U choices = 0;
void dag(Position p, bool minimized) {
  auto [key, r] = tables.get(p);
  if (!key || !emitted.insert(key).second)
    return;
  auto l = legal(p);
  if (!l.count) {
    require(r == 1, "bad terminal");
    return;
  }
  if (r > 0) {
    Move pick{};
    if (minimized)
      pick = plans.at(key).pick;
    else {
      int score = MaxMoves + 1;
      for (int i = 0; i < l.count; i++) {
        auto m = l.items[i];
        auto child = play(p, m);
        auto [id, rank] = tables.get(child);
        if (rank != 1 - r)
          continue;
        int branches = emitted.contains(id) ? 0 : legal(child).count;
        if (branches < score) {
          score = branches;
          pick = m;
          if (!score)
            break;
        }
      }
      require(score <= MaxMoves && r > 1, "missing shortest win");
    }
    cout << uci(pick) << '\n';
    ++choices;
    dag(play(p, pick), minimized);
  } else {
    sort(l.items, l.items + l.count, [](Move a, Move b) {
      return 64 * a.from + a.to < 64 * b.from + b.to;
    });
    for (int i = 0; i < l.count; i++) {
      auto child = play(p, l.items[i]);
      int rank = tables.get(child).rank;
      require(rank > 0 && rank < -r, "invalid loss edge");
      dag(child, minimized);
    }
  }
}
int main(int argc, char **argv) try {
  ios::sync_with_stdio(false);
  require(argc == 3 || argc == 4,
          "usage: export DIR 'FEN' [max_tree_nodes|dag|mindag]");
  auto p = parse(argv[2]);
  istringstream f(argv[2]);
  string a, b, c, d;
  int clock;
  require((f >> a >> b >> c >> d >> clock) && c == "-" && d == "-" &&
              clock >= 0 && clock < 99,
          "invalid clock or rights");
  tables.open_family(argv[1], p);
  int r = tables.get(p).rank;
  cerr << "rank=" << r << endl;
  if (argc == 4 &&
      (string_view(argv[3]) == "dag" || string_view(argv[3]) == "mindag")) {
    require(r, "draw requires a different certificate");
    bool minimized = string_view(argv[3]) == "mindag";
    if (minimized)
      cerr << "tree=" << solve(p, overflow) << " memo=" << plans.size() << endl;
    cout << (r > 0 ? "win" : "loss") << '\n';
    dag(p, minimized);
    cerr << "nonterminal_dag=" << emitted.size() << " winning_moves=" << choices
         << endl;
    return cout ? 0 : 1;
  }
  U limit = argc == 4 ? stoull(argv[3]) : 5000000;
  require(limit > 0 && limit < overflow, "bad tree size limit");
  U size = solve(p, overflow);
  cerr << "tree=" << size << " memo=" << plans.size() << endl;
  require(size <= limit, "tree size exceeds limit");
  emit(p, clock);
  cout << '\n';
  return cout ? 0 : 1;
} catch (const exception &e) {
  cerr << e.what() << '\n';
  return 1;
}
