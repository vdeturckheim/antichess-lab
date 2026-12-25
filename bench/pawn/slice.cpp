// Extract just White to move with the promoted black piece on a1..d1.
// Read the entire original file so the caller can verify its SHA-256.
#include <array>
#include <iostream>
#include <stdexcept>
int main(int argc, char **argv) try {
  if (argc != 2)
    throw std::runtime_error("usage: slice n");
  int n = std::stoi(argv[1]);
  if (n < 1 || n > 7)
    throw std::runtime_error("bad n");
  long long size = 1;
  for (int i = 1; i <= n; i++)
    size = size * (65 - i) / i;
  std::array<short, 65536> block;
  std::array<signed char, 32768> dest;
  std::cin.exceptions(std::ios::badbit | std::ios::failbit);
  std::cout.exceptions(std::ios::badbit | std::ios::failbit);
  for (long long i = 0; i < 32 * size;) {
    int count = std::min<long long>(block.size(), 32 * size - i);
    std::cin.read((char *)block.data(), count * 2);
    if (i < 8 * size) {
      int take = std::min<long long>(count, 8 * size - i);
      for (int j = 0; j < take; j += 2) {
        if (block[j] < -127 || block[j] > 127)
          throw std::runtime_error("promotion rank overflow");
        dest[j / 2] = block[j];
      }
      std::cout.write((char *)dest.data(), take / 2);
    }
    i += count;
  }
  if (std::cin.peek() != EOF)
    throw std::runtime_error("trailing data");
  return 0;
} catch (std::exception &e) {
  std::cerr << e.what() << "\n";
  return 1;
}
