// Test recorded WDL exits with the same Rust engine as the pilot.
// Reading a table is not a replay of the underlying game tree.
#include <array>
#include <cctype>
#include <cstdint>
#include <iostream>
#include <sstream>
#include <stdexcept>
#include <string>
#include <string_view>
extern "C" std::size_t load_tables();
extern "C" int probe(const std::uint8_t *, int, int);

int main() try {
    if (!load_tables()) throw std::runtime_error("no tables in WDL");
    std::string line;
    while (std::getline(std::cin, line)) {
        std::istringstream in(line);
        std::string key, board, side, castle, ep;
        if (!(in >> key >> board >> side >> castle >> ep) ||
            (side != "b" && side != "w") || castle != "-" || ep != "-")
            throw std::runtime_error("unexpected FEN in this experiment");
        std::array<std::uint8_t, 64> squares{};
        int rank = 7, file = 0;
        for (unsigned char c : board) {
            if (c == '/' && file == 8 && rank > 0) {
                --rank;
                file = 0;
            } else if (c >= '1' && c <= '8') {
                file += c - '0';
            } else {
                auto piece = std::string_view(" pnbrqk").find(std::tolower(c));
                if (!piece || piece > 6 || file >= 8) throw std::runtime_error("bad FEN");
                squares[rank * 8 + file++] = piece + (std::islower(c) ? 8 : 0);
            }
        }
        if (rank != 0 || file != 8) throw std::runtime_error("incomplete FEN");
        int expected = side == "w" ? 1 : -1;
        int actual = probe(squares.data(), side == "b", -1);
        if (expected != actual)
            throw std::runtime_error("missing or adverse WDL at " + key);
        std::cout << key << '\t' << (actual == 1 ? "Win" : "Loss") << '\n';
    }
    return !std::cin.eof() || !std::cout;
} catch (const std::exception& ex) {
    std::cerr << ex.what() << '\n';
    return 1;
}
