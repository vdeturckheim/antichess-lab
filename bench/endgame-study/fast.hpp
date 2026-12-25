// Direct square-array Bellman checker. Build independent nearest-first
// rays with signed coordinate steps. No solver attack masks, predecessor
// code, transfer maps or move lists are used.
namespace audit {
struct Line {
  int n = 0;
  unsigned char sq[7]{};
};
struct Geometry {
  Line rays[4][64][8]{};
  int translation[64][4][64]{}, base[64]{}, adj[64][64]{};
  Geometry() {
    const int dx[] = {1, 1, 0, -1, -1, -1, 0, 1},
              dy[] = {0, 1, 1, 1, 0, -1, -1, -1};
    const int nx[] = {1, 2, 2, 1, -1, -2, -2, -1},
              ny[] = {2, 1, -1, -2, -2, -1, 1, 2};
    for (int s = 0; s < 64; ++s) {
      for (int role = 0; role < 4; ++role)
        for (int d = 0; d < 8; ++d) {
          if (role == 1 && (d & 1))
            continue;
          int u = role ? dx[d] : nx[d], v = role ? dy[d] : ny[d];
          Line &line = rays[role][s][d];
          for (int x = s % 8 + u, y = s / 8 + v;
               unsigned(x) < 8 && unsigned(y) < 8; x += u, y += v) {
            line.sq[line.n++] = 8 * y + x;
            if (role == 3)
              adj[s][8 * y + x] = 1;
            if (role == 0 || role == 3)
              break;
          }
        }
      auto flip = [=](int q) {
        int x = q % 8, y = q / 8;
        if (s % 8 >= 4)
          x = 7 - x;
        if (s / 8 >= 4)
          y = 7 - y;
        if (std::min(s % 8, 7 - s % 8) < std::min(s / 8, 7 - s / 8))
          std::swap(x, y);
        return x + 8 * y;
      };
      int x = flip(s) % 8, y = flip(s) / 8;
      base[s] = (x + y * (7 - y) / 2) << 24;
      for (int j = 0; j < 4; ++j)
        for (int t = 0; t < 64; ++t)
          translation[s][j][t] = flip(t) << (6 * j);
    }
  }
  int reply(int s, const int *p, const Layer &w) const {
    int worst = 0;
    for (int j = 0; j < 4; ++j)
      if (adj[s][p[j]]) {
        int slot[4] = {0, p[j], 0, 0};
        int k = 0;
        for (int i = 0; i < 4; ++i)
          if (i != j) {
            slot[k] = p[i];
            k = k == 0 ? 2 : k + 1;
          }
        int id = slot[0] + slot[1] * 65 + slot[2] * 4225 + slot[3] * 274625;
        int r = four[j][2 * id];
        if (r <= 0)
          return 0;
        worst = std::max(worst, r + 1);
      }
    if (worst)
      return worst;
    for (const auto &line : rays[3][s])
      if (line.n) {
        int t = line.sq[0];
        auto &v = translation[t];
        int d = w[base[t] + v[0][p[0]] + v[1][p[1]] + v[2][p[2]] + v[3][p[3]]];
        if (!d)
          return 0;
        worst = std::max(worst, d + 2);
      }
    return worst;
  }
  int offer(int id, const int *p, const unsigned char *occ,
            const Layer &b) const {
    int best = 255;
    for (int j = 0; j < 4; ++j) {
      int baseId = id - (p[j] << (j * 6));
      for (auto &line : rays[j][p[j]])
        for (int k = 0; k < line.n; ++k) {
          int t = line.sq[k];
          if (occ[t] == 2)
            return 0;
          if (occ[t])
            break;
          int d = b[baseId + (t << (j * 6))];
          if (d)
            best = std::min(best, d);
        }
    }
    return best == 255 ? 0 : best;
  }
};
inline void verifyFast(const Layer &w, const Layer &b) {
  const Geometry g;
  int errors = 0;
  U wins = 0, losses = 0, all = 0;
  int wm = 0, bm = 0;
#pragma omp parallel for schedule(dynamic, 16384)                              \
    reduction(+ : errors, wins, losses, all) reduction(max : wm, bm)
  for (int key = 0; key < size5; ++key) {
    int bucket = key >> 24, y = bucket >= 9   ? 3
                                : bucket >= 7 ? 2
                                : bucket >= 4 ? 1
                                              : 0;
    int x = bucket - y * (7 - y) / 2;
    int s = x + 8 * y, p[4];
    unsigned char occ[64] = {};
    occ[s] = 2;
    bool valid = true;
    int mirror = bucket;
    for (int j = 3; j >= 0; --j) {
      int a = p[j] = (key >> (6 * j)) & 63;
      valid &= occ[a] == 0;
      occ[a] = 1;
      mirror = mirror * 64 + 8 * (a % 8) + a / 8;
    }
    if (!valid) {
      errors += w[key] != 0 || b[key] != 0;
      continue;
    }
    int weight = 8;
    if (x == y) {
      if (key > mirror)
        continue;
      errors += w[key] != w[mirror] || b[key] != b[mirror];
      if (key == mirror)
        weight = 4;
    }
    int v = g.offer(key, p, occ, b);
    int r = g.reply(s, p, w);
    errors += w[key] != v || b[key] != r;
    all += weight;
    if (v)
      wins += weight;
    if (r)
      losses += weight;
    wm = std::max(wm, v);
    bm = std::max(bm, r - 1);
  }
  if (errors || wins != 312083784 || losses != 130435240 || all != 914941440 ||
      wm != 114 || bm != 113)
    throw std::runtime_error("fast verification errors=" +
                             std::to_string(errors));
}
} // namespace audit
