// Stream a single raw table through a symmetry filter. The first digit
// of the base-65 key is either absent or in the a1-d1-d4 triangle.
#include <array>
#include <iostream>
#include <stdexcept>
int main() {
  std::ios::sync_with_stdio(false);
  std::array<char, 65 * 4> row;
  for (int i = 0; i < 65 * 65 * 65; ++i) {
    if (!std::cin.read(row.data(), row.size()))
      throw std::runtime_error("short input");
    for (int y = 0; y < 4; ++y)
      std::cout.write(row.data() + 4 * (8 * y + y), 4 * (4 - y));
    std::cout.write(row.data() + 4 * 64, 4);
  }
  if (std::cin.get() != EOF || !std::cout.flush())
    throw std::runtime_error("bad stream");
}
