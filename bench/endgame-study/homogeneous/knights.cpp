// Scan the 7NvK rank stream. The sign is for the mover.
#include <bit>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <iterator>
#include <stdexcept>
static_assert(std::endian::native == std::endian::little);
static int16_t block[2 << 18];
int main() {
  using U = uint64_t;
  U count[2][2][128]{};
  U scanned = 0;
  while (size_t n = fread(block, sizeof(*block), std::size(block), stdin)) {
    for (size_t j = 0; j < n; j++) {
      int v = block[j];
      if (!v)
        continue;
      if (std::abs(v) > 128)
        throw std::runtime_error("invalid rank");
      ++count[(scanned + j) & 1][v < 0][std::abs(v) - 1];
    }
    scanned += n;
  }
  if (ferror(stdin) || scanned != 19878918144ULL)
    throw std::runtime_error("size");
  puts("material,turn,plies,wins,losses");
  for (int side = 0; side < 2; side++)
    for (int d = 0; d < 128; d++) {
      auto w = count[side][0][d], l = count[side][1][d];
      if (w + l)
        printf("NNNNNNNvK,%c,%d,%llu,%llu\n", side ? 'b' : 'w', d, 4ULL * w,
               4ULL * l);
    }
}
