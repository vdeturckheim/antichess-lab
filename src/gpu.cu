#include "antichess.hpp"
#include <algorithm>
#include <cuda_runtime.h>
#include <stdexcept>
#include <vector>
using namespace anti;
void check(cudaError_t status) {
  if (status != cudaSuccess)
    throw std::runtime_error(cudaGetErrorString(status));
}
#include "board.hpp"
__global__ void search_moves(const Board *input, Expansion *output,
                             const Tables *lookup, int n, bool follow) {
  int i = blockIdx.x * blockDim.x + threadIdx.x;
  if (i < n)
    frontier(input[i], *lookup, output[i], follow);
}
void gpu_expand(const Board *boards, Expansion *result, int n, bool follow) {
  struct Workspace {
    Board *input = nullptr;
    Expansion *output = nullptr;
    Tables *lookup = nullptr;
    Workspace() {
      check(cudaMallocHost(&input, 65536 * sizeof(Board)));
      check(cudaMallocHost(&output, 65536 * sizeof(Expansion)));
      check(cudaMalloc(&lookup, sizeof(Tables)));
      check(
          cudaMemcpy(lookup, &tables, sizeof(Tables), cudaMemcpyHostToDevice));
    }
    ~Workspace() {
      cudaFreeHost(input);
      cudaFreeHost(output);
      cudaFree(lookup);
    }
  };
  static Workspace ws;
  std::copy_n(boards, n, ws.input);
  search_moves<<<(n + 127) / 128, 128>>>(ws.input, ws.output, ws.lookup, n,
                                         follow);
  check(cudaGetLastError());
  check(cudaDeviceSynchronize());
  std::copy_n(ws.output, n, result);
}
