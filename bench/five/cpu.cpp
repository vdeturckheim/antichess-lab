// OpenMP reverse CSR with thread-local frontiers and atomic edge counters.
#include "five.cu"
#include <atomic>
#include <memory>
#include <omp.h>
constexpr auto relaxed = std::memory_order_relaxed;
template <class T> auto refAt(T &x) { return std::atomic_ref<T>(x); }
struct alignas(64) Work {
  std::vector<int> ids;
};
int main(int argc, char **argv) try {
  if (argc < 2 || argc > 3)
    throw std::runtime_error("cpu MATERIAL [table.i16]");
  std::string name = argv[1];
  auto layout = material(name);
  int size = 22;
  for (int i = 1; i < layout.count; i++)
    size *= 65;
  std::vector<Rank> rank(size);
  auto start = Clock::now();
  std::vector<unsigned long long> end(size);
  std::vector<unsigned char> left(size);
  std::vector<Work> local(omp_get_max_threads());
  std::unique_ptr<int[]> edges;
  unsigned long long total = 0;
  for (int pass = 0; pass < 2; pass++) {
#pragma omp parallel for schedule(dynamic, 4096)
    for (int i = 0; i < size; i++) {
      Five f = layout;
      Board b{};
      if (!f.decode(i, b))
        continue;
      MoveBuffer<108> l;
      expand(b, tables, l);
      if (l.count <= 0) {
        if (!pass) {
          rank[i] = l.count < 0 ? -1 : 1;
          local[omp_get_thread_num()].ids.push_back(i);
        }
        continue;
      }
      if (!pass)
        left[i] = l.count;
      for (int j = 0; j < l.count; j++) {
        int child = f.child(l.moves[j], b.turn);
        auto k = refAt(end[child]).fetch_add(1, relaxed);
        if (pass)
          edges[k] = i;
      }
    }
    if (!pass) {
      for (auto &v : end) {
        auto n = v;
        v = total;
        total += n;
      }
      edges.reset(new int[total]);
    }
  }
  auto built = Clock::now();
  std::cerr << name << " edges=" << total << " build_s="
            << std::chrono::duration<double>(built - start).count() << " "
            << std::flush;
  int depth = 1;
  std::vector<int> active;
  for (;;) {
    active.clear();
    for (auto &w : local) {
      active.insert(active.end(), w.ids.begin(), w.ids.end());
      w.ids.clear();
    }
    if (active.empty())
      break;
    if (++depth >= 32767)
      throw std::runtime_error("overflow");
#pragma omp parallel for schedule(dynamic, 512)
    for (int i = 0; i < int(active.size()); i++) {
      int child = active[i];
      bool win = refAt(rank[child]).load(relaxed) > 0;
      for (auto j = child ? end[child - 1] : 0; j < end[child]; j++) {
        int p = edges[j];
        auto r = refAt(rank[p]);
        if (r.load(relaxed))
          continue;
        if (win && refAt(left[p]).fetch_sub(1, relaxed) != 1)
          continue;
        Rank old = 0;
        if (r.compare_exchange_strong(old, win ? -depth : depth, relaxed))
          local[omp_get_thread_num()].ids.push_back(p);
      }
    }
  }
  auto solved = Clock::now();
  std::cerr << "rounds=" << depth << " cpu_s="
            << std::chrono::duration<double>(solved - start).count() << " "
            << std::flush;
  verify(layout, rank, name);
  std::cerr << "cpu_verify_s="
            << std::chrono::duration<double>(Clock::now() - solved).count()
            << std::endl;
  if (argc == 3) {
    std::ofstream file(argv[2], std::ios::binary);
    file.exceptions(std::ios::badbit | std::ios::failbit);
    file.write(reinterpret_cast<char *>(rank.data()), size * 2LL);
    file.close();
  }
} catch (const std::exception &e) {
  std::cerr << e.what() << std::endl;
  return 1;
}
