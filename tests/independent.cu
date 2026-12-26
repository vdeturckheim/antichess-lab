// Compile as a standalone experiment to use the same internal CUDA subtree
// worker as the solver, without exposing its allocator as a public API.
#include "../src/gpu.cu"
#include "../src/proof.hpp"
#include <random>
#include <set>
using Clock = std::chrono::steady_clock;
namespace anti {
__global__ void independent(const Board *boards, State *states, Node *trees,
                            unsigned budget, const Tables *lookup) {
  unsigned i = blockIdx.x * blockDim.x + threadIdx.x;
  Node *tree = trees + size_t(i) * budget;
  tree[0] = Node{};
  states[i].limit = budget;
  states[i].used = 1;
  states[i].stop = 0;
  explore(tree, states + i, 0, boards[i], *lookup, 0, budget);
}
// Copy a breadth-first certificate into mapped host memory. Until an
// entry is processed its first field still addresses the source tree.
__global__ void extract(const Node *arena, Node *output, unsigned budget) {
  size_t offset = size_t(blockIdx.x * blockDim.x + threadIdx.x) * budget;
  const Node *source = arena + offset;
  Node *proof = output + offset;
  proof[0] = source[0];
  if (!proof[0].solved())
    return;
  unsigned tail = 1;
  for (unsigned i = 0; i < tail; i++) {
    Node parent = proof[i];
    if (!parent.count)
      continue;
    proof[i].first = tail;
    if (!parent.proof)
      proof[i].count = 1;
    for (unsigned j = 0; j < parent.count; j++) {
      Node child = source[parent.first + j];
      if (!parent.proof && child.disproof)
        continue;
      proof[tail++] = child;
      if (!parent.proof)
        break;
    }
  }
}
int replay(const Node *tree, int size, Position p) {
  if (!tree[0].solved())
    return 0;
  Verifier verifier{{tree, size_t(size)}};
  std::ostringstream json;
  try {
    verifier.check(0, p, 0, json);
  } catch (const DrawRisk &) {
    return 0;
  }
  return tree[0].proof ? -1 : 1;
}
} // namespace anti
#ifndef ANTICHESS_INDEPENDENT_KERNELS_ONLY
int main(int argc, char **argv) {
  int pieces = argc > 1 ? std::stoi(argv[1]) : 3;
  if (pieces != 3 && pieces != 4)
    return 1;
  constexpr int count = 16384;
  const int budget = argc > 3 ? std::stoi(argv[3]) : 4096;
  if (budget < 1 || budget > 16384) return 1;
  std::mt19937 rng(341);
  std::vector<Position> positions;
  std::vector<Board> boards;
  std::set<unsigned> unique;
  while (positions.size() < count) {
    Position p{};
    p.side = rng() % 2;
    unsigned key = p.side;
    int codes[] = {Rook, Bishop | 8, Knight, King | 8};
    for (int j = 0; j < pieces; j++) {
      unsigned s = rng() % 64;
      while (p.squares[s])
        s = rng() % 64;
      p.squares[s] = codes[j];
      key = key * 64 + s;
    }
    if (!unique.insert(key).second)
      continue;
    positions.push_back(p);
    boards.emplace_back(p);
  }
  Board *input;
  Tables *lookup;
  State *states;
  Node *trees;
  check(cudaMalloc(&lookup, sizeof(Tables)));
  check(cudaMemcpy(lookup, &tables, sizeof(Tables), cudaMemcpyHostToDevice));
  check(cudaMalloc(&input, count * sizeof(Board)));
  check(cudaMalloc(&states, count * sizeof(State)));
  const size_t bytes = size_t(count) * budget * sizeof(Node);
  check(cudaMallocHost(&trees, bytes));
  bool copy = argc > 2 && std::string(argv[2]) == "copy";
  bool compact = argc > 2 && std::string(argv[2]) == "compact";
  Node *arena = trees;
  if (copy || compact)
    check(cudaMalloc(&arena, bytes));
  std::vector<Dfpn> workers(omp_get_max_threads());
  std::vector<int> cpu(count), gpu(count);
  for (int trial = 0; trial <= 5; trial++) {
    for (int lane = 0; lane < 2; lane++) {
      bool device = (lane + trial) % 2;
      auto start = Clock::now();
      if (device) {
        check(cudaMemcpy(input, boards.data(), count * sizeof(Board),
                         cudaMemcpyHostToDevice));
        independent<<<count / 128, 128>>>(input, states, arena, budget, lookup);
        check(cudaGetLastError());
        if (compact) {
          extract<<<count / 128, 128>>>(arena, trees, budget);
          check(cudaGetLastError());
        }
        check(cudaDeviceSynchronize());
        if (copy) {
          auto transfer = Clock::now();
          check(cudaMemcpy(trees, arena, bytes, cudaMemcpyDeviceToHost));
          std::cout << "copy_ms="
                    << std::chrono::duration<double, std::milli>(Clock::now() -
                                                                 transfer)
                           .count()
                    << std::endl;
        }
#pragma omp parallel for schedule(dynamic, 32)
        for (int i = 0; i < count; i++)
          gpu[i] = replay(trees + size_t(i) * budget, budget, positions[i]);
      } else {
#pragma omp parallel for schedule(dynamic, 32)
        for (int i = 0; i < count; i++) {
          auto &worker = workers[omp_get_thread_num()];
          worker.solve(boards[i], budget, 1);
          cpu[i] = replay(worker.storage.get(),
                          std::min(unsigned(budget), worker.used.load()),
                          positions[i]);
        }
      }
      double ms =
          std::chrono::duration<double, std::milli>(Clock::now() - start)
              .count();
      auto &results = device ? gpu : cpu;
      int solved = count - std::count(results.begin(), results.end(), 0);
      std::cout << pieces << "," << trial << "," << (device ? "gpu" : "cpu")
                << "," << solved << "," << ms << std::endl;
    }
    int both = 0;
    for (int i = 0; i < count; i++)
      if (cpu[i] && gpu[i]) {
        if (cpu[i] != gpu[i])
          throw std::runtime_error("outcome mismatch");
        both++;
      }
    std::cout << "common=" << both << std::endl;
  }
  if (copy || compact)
    cudaFree(arena);
  cudaFreeHost(trees);
  cudaFree(input);
  cudaFree(lookup);
  cudaFree(states);
}
#endif
