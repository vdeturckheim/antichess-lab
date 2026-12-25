#include "antichess.hpp"
#include "probe.hpp"
#include "proof.hpp"
#include <algorithm>
#include <chrono>
#include <iostream>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>

using namespace anti;
Position parse(const std::string &fen) {
  std::istringstream input(fen);
  std::string board, side, castling, ep;
  if (!(input >> board >> side >> castling >> ep))
    throw std::runtime_error("invalid FEN");
  Position p;
  int rank = 7, file = 0;
  const std::string pieces = " PNBRQK";
  for (char c : board) {
    if (c == '/') {
      if (file != 8 || rank == 0)
        throw std::runtime_error("invalid rank");
      --rank;
      file = 0;
      continue;
    }
    if (c >= '1' && c <= '8') {
      file += c - '0';
      continue;
    }
    auto type = pieces.find(char(std::toupper(c)));
    if (type == std::string::npos || !type || file >= 8)
      throw std::runtime_error("invalid piece");
    p.squares[rank * 8 + file++] = uint8_t(type | (std::islower(c) ? 8 : 0));
  }
  if (rank != 0 || file != 8 || (side != "w" && side != "b"))
    throw std::runtime_error("invalid FEN");
  p.side = side == "b";
  if (ep != "-") {
    if (ep.size() != 2 || ep[0] < 'a' || ep[0] > 'h' ||
        ep[1] != (p.side ? '3' : '6'))
      throw std::runtime_error("invalid en passant");
    p.ep = (ep[1] - '1') * 8 + ep[0] - 'a';
    if (p.squares[p.ep] ||
        p.squares[p.ep + (p.side ? 8 : -8)] != (Pawn | ((1 - p.side) << 3)))
      throw std::runtime_error("missing en passant pawn");
  }
  return p;
}
std::string uci(Move m) {
  std::string s{char('a' + m.from % 8), char('1' + m.from / 8),
                char('a' + m.to % 8), char('1' + m.to / 8)};
  if (m.promotion)
    s += " pnbrqk"[m.promotion];
  return s;
}
std::vector<Moves> generate(const std::vector<Position> &positions, bool cuda) {
  std::vector<Moves> moves(positions.size());
  std::vector<Board> boards;
  std::vector<Expansion> results;
  for (size_t start = 0; start < positions.size(); start += 65536) {
    int n = std::min<size_t>(65536, positions.size() - start);
    boards.clear();
    results.resize(n);
    for (int i = 0; i < n; i++)
      boards.emplace_back(positions[start + i]);
#ifdef ENABLE_CUDA
    if (cuda)
      gpu_expand(boards.data(), results.data(), n, false);
    else
#endif
      for (int i = 0; i < n; i++)
        expand(boards[i], tables, results[i]);
    for (int i = 0; i < n; i++) {
      auto &result = results[i];
      auto &list = moves[start + i];
      if (result.count > 64)
        list = legal(positions[start + i]);
      else {
        list.count = std::max(0, result.count);
        std::copy_n(result.moves, list.count, list.items);
      }
    }
  }
  return moves;
}
int main(int argc, char **argv) {
  try {
    std::string mode = argc > 1 ? argv[1] : "cpu";
    std::vector<Position> positions;
    std::vector<int> clocks;
    for (std::string line; std::getline(std::cin, line);)
      if (!line.empty()) {
        positions.push_back(parse(line));
        std::istringstream fen(line);
        std::string field;
        for (int i = 0; i < 4; i++) {
          fen >> field;
          if (mode == "probe" && i == 2 && field != "-")
            throw std::runtime_error("probe does not support castling rights");
        }
        int clock = 0;
        if (!(fen >> clock) && mode == "probe")
          throw std::runtime_error("probe requires a halfmove clock");
        if (clock < 0)
          throw std::runtime_error("invalid halfmove clock");
        clocks.push_back(clock);
      }
    if (mode == "probe") {
      if (argc != 3)
        throw std::runtime_error("expected probe TABLE_DIRECTORY");
      for (size_t i = 0; i < positions.size(); ++i) {
        if (clocks[i] || positions[i].ep >= 0)
          throw std::runtime_error(
              "probe requires a fresh clock and no en passant");
        std::cout << Probe(argv[2], positions[i]).line(positions[i], uci)
                  << "\n";
      }
      return 0;
    }
    if (mode != "cpu" && mode != "dfpn"
#ifdef ENABLE_CUDA
        && mode != "gpu" && backend(mode) == Backend::host
#endif
    )
      throw std::runtime_error("unsupported backend");
    if (argc > 2 && std::string(argv[2]) == "prove") {
      auto budget = argc > 3 ? std::stoull(argv[3]) : 10000000;
      const auto device = backend(mode);
      int batch = 64;
      if (argc > 4)
        batch = std::stoi(argv[4]);
      else if (mode == "dfpn")
        batch = 2;
      else if (mode == "gpu")
        batch = 256;
      else if (mode == "cpu")
        batch = 32;
      else if (device == Backend::branches)
        batch = 128;
      else if (device == Backend::burst || ticketMode(device))
        batch = 4096;
      else if (device == Backend::wave || device == Backend::graph)
        batch = 512;
      int burst = mode == "burst" ? (argc > 5 ? std::stoi(argv[5]) : 8) : 0;
      if (mode == "burst" && (burst < 1 || burst > 1024))
        throw std::runtime_error("invalid local budget");
      if (mode == "branches" && batch > 256)
        throw std::runtime_error("maximum branch width is 256");
      if (!budget || budget > 1000000000 || batch < 1 || batch > 65536)
        throw std::runtime_error("invalid budget or batch");
      for (size_t i = 0; i < positions.size(); i++)
        prove(positions[i], budget, batch, mode, clocks[i], burst);
      return 0;
    }
    if (mode != "cpu" && mode != "gpu")
      throw std::runtime_error("expected prove");
    auto start = std::chrono::steady_clock::now();
    auto results = generate(positions, mode == "gpu");
    double seconds =
        std::chrono::duration<double>(std::chrono::steady_clock::now() - start)
            .count();
    for (auto &moves : results) {
      std::vector<std::string> strings;
      for (int i = 0; i < moves.count; ++i)
        strings.push_back(uci(moves.items[i]));
      std::sort(strings.begin(), strings.end());
      for (auto &s : strings)
        std::cout << s << " ";
      std::cout << "\n";
    }
    std::cerr << mode << ": " << positions.size() << " positions in " << seconds
              << " s (" << positions.size() / seconds << " positions/s)\n";
  } catch (const std::exception &error) {
    std::cerr << error.what() << "\n";
    return 1;
  }
}
