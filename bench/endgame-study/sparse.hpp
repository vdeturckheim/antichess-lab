// Switch from dense value iteration to exact updates of changed predecessors.
// All arrays retain the same layout. A finite White win can only get faster.
#include <atomic>
#include <omp.h>
using Queue = std::vector<int>;
struct alignas(64) LocalList {
  Queue keys;
};
struct Work {
  std::vector<LocalList> lists;
  Queue active;
  Work() : lists(omp_get_max_threads()) {}
  void append(int key) { lists[omp_get_thread_num()].keys.push_back(key); }
  void collect() {
    active.clear();
    size_t n = 0;
    for (auto &l : lists)
      n += l.keys.size();
    active.reserve(n);
    for (auto &l : lists) {
      active.insert(active.end(), l.keys.begin(), l.keys.end());
      l.keys.clear();
    }
  }
};
constexpr auto relaxed = std::memory_order_relaxed;
int sparseCPU(Layer &w, Layer &b, int cutoff) {
  Work work;
  for (int i = 0; i < cutoff; ++i) {
#pragma omp parallel for schedule(dynamic, 16384)
    for (int key = 0; key < size5; ++key) {
      Board p(key);
      if (!p.valid() || (i && (mask[3][p.king] & p.occ)))
        continue;
      b[key] = p.black(w, !i);
    }
#pragma omp parallel for schedule(dynamic, 16384)
    for (int key = 0; key < size5; ++key) {
      Board p(key);
      if (!p.valid())
        continue;
      int v = p.white(key, b);
      if (i == cutoff - 1 && w[key] != v)
        work.append(key);
      w[key] = v;
    }
  }
  work.collect();
  std::vector<U> seen(size5 / 64);
  auto claim = [&](int k) {
    auto word = std::atomic_ref<U>(seen[k >> 6]);
    U m = bit(k & 63);
    return !(word.fetch_or(m, relaxed) & m);
  };
  for (int i = cutoff; i < 60; ++i) {
    if (work.active.empty())
      return i;
    std::fill(seen.begin(), seen.end(), 0);
    auto update = [&](int id) {
      if (!claim(id))
        return;
      int d = Board(id).black(w, false);
      if (d != b[id]) {
        b[id] = d;
        work.append(id);
      }
    };
#pragma omp parallel for schedule(dynamic, 1024)
    for (size_t x = 0; x < work.active.size(); ++x) {
      Board p(work.active[x]);
      U white = p.occ ^ bit(p.king);
      U origins = mask[3][p.king] & ~white;
      while (origins) {
        int s = pop(origins);
        if (mask[3][s] & white)
          continue; // compulsory capture
        int key = p.quiet(s);
        update(key);
        // Either diagonal orientation could have moved here.
        int mirror = Board(key).mirror(key);
        if (mirror != key)
          update(mirror);
      }
    }
    work.collect();
    std::fill(seen.begin(), seen.end(), 0);
#pragma omp parallel for schedule(dynamic, 512)
    for (size_t x = 0; x < work.active.size(); ++x) {
      int key = work.active[x];
      Board p(key);
      Ply d = b[key];
      for (int j = 0; j < 4; ++j) {
        int base = key ^ (p.a[j] << (6 * j));
        U origins = p.attacks(j) & ~p.occ;
        while (origins) {
          int id = base | (pop(origins) << (6 * j));
          auto old = std::atomic_ref<Ply>(w[id]);
          Ply cur = old.load(relaxed);
          if (cur && cur <= d)
            continue;
          if (!cur) {
            Board q(id);
            if ((q.attacks(0) | q.attacks(1) | q.attacks(2) | q.attacks(3)) &
                bit(q.king))
              continue;
          }
          while (!cur || cur > d) {
            if (old.compare_exchange_weak(cur, d, relaxed)) {
              if (claim(id))
                work.append(id);
              break;
            }
          }
        }
      }
    }
    work.collect();
  }
  throw std::runtime_error("sparse CPU did not converge");
}
