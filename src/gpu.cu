#include "antichess.hpp"
#include <cuda_runtime.h>
#include <vector>
#include <stdexcept>
using namespace anti;
void check(cudaError_t status) {
    if (status != cudaSuccess) throw std::runtime_error(cudaGetErrorString(status));
}
__global__ void generate(const Position* positions, Moves* result, size_t count) {
    size_t index = size_t(blockIdx.x) * blockDim.x + threadIdx.x;
    if (index < count) result[index] = legal(positions[index]);
}
std::vector<Moves> gpu_moves(const std::vector<Position>& positions) {
    std::vector<Moves> results(positions.size());
    if (positions.empty()) return results;
    Position* input = nullptr;
    Moves* output = nullptr;
    try {
        check(cudaMalloc(&input, positions.size()*sizeof(Position)));
        check(cudaMalloc(&output, results.size()*sizeof(Moves)));
        check(cudaMemcpy(input, positions.data(), positions.size()*sizeof(Position), cudaMemcpyHostToDevice));
        generate<<<(positions.size()+127)/128, 128>>>(input, output, positions.size());
        check(cudaGetLastError());
        check(cudaMemcpy(results.data(), output, results.size()*sizeof(Moves), cudaMemcpyDeviceToHost));
    } catch (...) {
        cudaFree(input);
        cudaFree(output);
        throw;
    }
    cudaFree(input);
    cudaFree(output);
    return results;
}
