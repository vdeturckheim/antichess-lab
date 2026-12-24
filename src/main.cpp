#include "antichess.hpp"
#include "proof.hpp"
#include <algorithm>
#include <chrono>
#include <iostream>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>

using namespace anti;
Position parse(const std::string& fen) {
    std::istringstream input(fen);
    std::string board, side, castling, ep;
    if (!(input >> board >> side >> castling >> ep)) throw std::runtime_error("invalid FEN");
    Position p;
    int rank = 7, file = 0;
    const std::string pieces = " PNBRQK";
    for (char c : board) {
        if (c == '/') { if (file != 8 || rank == 0) throw std::runtime_error("invalid rank"); --rank; file = 0; continue; }
        if (c >= '1' && c <= '8') { file += c - '0'; continue; }
        auto type = pieces.find(char(std::toupper(c)));
        if (type == std::string::npos || !type || file >= 8) throw std::runtime_error("invalid piece");
        p.squares[rank * 8 + file++] = uint8_t(type | (std::islower(c) ? 8 : 0));
    }
    if (rank != 0 || file != 8 || (side != "w" && side != "b")) throw std::runtime_error("invalid FEN");
    p.side = side == "b";
    if (ep != "-") {
        if (ep.size() != 2 || ep[0] < 'a' || ep[0] > 'h' || ep[1] < '1' || ep[1] > '8') throw std::runtime_error("invalid en passant");
        p.ep = (ep[1]-'1')*8 + ep[0]-'a';
    }
    return p;
}
std::string uci(Move m) {
    std::string s{char('a'+m.from%8), char('1'+m.from/8), char('a'+m.to%8), char('1'+m.to/8)};
    if (m.promotion) s += " pnbrqk"[m.promotion];
    return s;
}
#ifdef ENABLE_CUDA
std::vector<Moves> gpu_moves(const std::vector<Position>& positions);
#endif
std::vector<Moves> cpu_moves(const std::vector<Position>& positions) {
    std::vector<Moves> results;
    results.reserve(positions.size());
    for (auto& p : positions) results.push_back(legal(p));
    return results;
}
int main(int argc, char** argv) {
    try {
        std::string mode = argc > 1 ? argv[1] : "cpu";
        std::vector<Position> positions;
        for (std::string line; std::getline(std::cin, line);) if (!line.empty()) positions.push_back(parse(line));
        Generator generator = nullptr;
        if (mode == "cpu") generator = cpu_moves;
#ifdef ENABLE_CUDA
        else if (mode == "gpu") generator = gpu_moves;
#endif
        else throw std::runtime_error("expected cpu or gpu");
        if (argc > 2 && std::string(argv[2]) == "prove") {
            if (positions.size() != 1) throw std::runtime_error("provide exactly one FEN");
            size_t budget = argc > 3 ? std::stoull(argv[3]) : 100000;
            prove(positions[0], budget, generator);
            return 0;
        }
        auto start = std::chrono::steady_clock::now();
        auto results = generator(positions);
        double seconds = std::chrono::duration<double>(std::chrono::steady_clock::now()-start).count();
        for (auto& moves : results) {
            std::vector<std::string> strings;
            for (int i = 0; i < moves.count; ++i) strings.push_back(uci(moves.items[i]));
            std::sort(strings.begin(), strings.end());
            for (auto& s : strings) std::cout << s << " ";
            std::cout << "\n";
        }
        std::cerr << mode << ": " << positions.size() << " positions in " << seconds << " s (" << positions.size()/seconds << " positions/s)\n";
    } catch (const std::exception& error) { std::cerr << error.what() << "\n"; return 1; }
}
