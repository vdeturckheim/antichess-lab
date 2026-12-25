#define KINGS_LIBRARY
#include "kings.cpp"

int main(int argc, char **argv) try {
  if (argc != 4)
    throw std::runtime_error("usage: sharp DIR n K|N");
  init();
  n = std::stoi(argv[2]);
  if (n < 1 || n > 7 ||
      (std::string(argv[3]) != "K" && std::string(argv[3]) != "N"))
    throw std::runtime_error("class");
  whiteType = *argv[3] == 'K' ? King : Knight;
  std::string file = std::string(argv[1]) + "/" + material() + ".i16";
  span = c[64][n];
  U bytes = 64 * span;
  int fd = open(file.c_str(), O_RDONLY);
  struct stat sb{};
  if (fd < 0 || fstat(fd, &sb) || U(sb.st_size) != bytes)
    throw std::runtime_error("bad table: " + file);
  table = static_cast<const int16_t *>(
      mmap(nullptr, bytes, PROT_READ, MAP_PRIVATE, fd, 0));
  close(fd);
  if (table == MAP_FAILED)
    throw std::runtime_error("map");
  U roots = 0, exceptions = 0;
  for (U i = 0; i < 32 * span; i++)
    if (std::abs(table[i]) > 77 && bound(i) > 76) {
      ++roots;
      if (!safe(i, 76)) {
        if (!exceptions)
          std::cerr << "first failure " << i << "\n";
        ++exceptions;
      }
    }
  audit();
  std::cout << material() << "," << roots << "," << exceptions << ","
            << cache.size() << "," << visits << "\n";
  return exceptions ? 1 : 0;
} catch (const std::exception &e) {
  std::cerr << e.what() << "\n";
  return 2;
}
