#pragma once
#include "../../src/board.hpp"
#include <cstdint>
#include <cstdlib>
#include <cstring>
#include <fcntl.h>
#include <stdexcept>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>

// Disposable, host-native staging format for exact strategies for one color.
// These files are built locally from replayed JSON, never distributed.
namespace graft {
using namespace anti;
using Id = uint32_t;
inline constexpr Id marker = 65535;
struct Header {
  uint64_t magic;
  Id bits, count;
};
struct Entry {
  Board board;
  Id id, span;
};
struct Edge {
  Id first;
  uint16_t count, move;
};
constexpr uint64_t tag = 0x48535046444e3031ULL;
constexpr uint64_t whiteTag = 0x48535046444e5731ULL;
inline Id address(const Board &b, Id bits) {
  Bits k = b.side[0] ^ (b.side[1] * 0x9e3779b97f4a7c15ULL);
  for (int i = 1; i <= 6; i++)
    k = (k ^ b.pieces[i]) * 0x517cc1b727220a95ULL;
  return (k >> (64 - bits)) ^ unsigned(b.turn);
}
struct View {
  const Header *head = nullptr;
  const Entry *table = nullptr;
  const Edge *nodes = nullptr;
  size_t length = 0, hits = 0;
  View() = default;
  View(const View &) = delete;
  void open(const char *path, bool black = true) {
    struct stat st{};
    int fd = ::open(path, O_RDONLY);
    if (fd < 0)
      throw std::runtime_error("missing local strategy pool");
    if (fstat(fd, &st) != 0 || st.st_size < off_t(sizeof(Header))) {
      close(fd);
      throw std::runtime_error("invalid pool");
    }
    length = st.st_size;
    void *p = mmap(nullptr, length, PROT_READ, MAP_SHARED, fd, 0);
    close(fd);
    if (p == MAP_FAILED)
      throw std::runtime_error("cannot map pool");
    head = static_cast<const Header *>(p);
    if (head->magic != (black ? tag : whiteTag) || head->bits < 1 || head->bits > 26 ||
        length != sizeof(Header) + (1ull << head->bits) * sizeof(Entry) +
                      size_t(head->count) * sizeof(Edge))
      throw std::runtime_error("pool size mismatch");
    table = reinterpret_cast<const Entry *>(head + 1);
    nodes = reinterpret_cast<const Edge *>(table + (1ull << head->bits));
  }
  Id find(const Board &b) {
    auto &e = table[address(b, head->bits)];
    if (!e.id || std::memcmp(&e.board, &b, sizeof b) != 0)
      return 0;
    if (e.id >= head->count)
      throw std::runtime_error("invalid pool reference");
    ++hits;
    return e.id;
  }
  ~View() {
    if (head)
      munmap(const_cast<Header *>(head), length);
  }
};
} // namespace graft
