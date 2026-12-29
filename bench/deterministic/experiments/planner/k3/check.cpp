#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#define CERT_LIBRARY
#include "bench/hard-search/check-dag.cpp"
#include <chrono>

int main(int argc, char **argv) try {
    if (argc != 3) throw std::runtime_error("usage: check PREFIX STREAM");
    auto start = std::chrono::steady_clock::now();
    std::ifstream keys(argv[1]), stream(argv[2]);
    std::string key;
    cert::check(std::getline(keys, key) && keys.peek() == EOF && stream, "input");
    Replay prefix{{}, {}};
    auto root = follow(key, prefix);
    cert::Replay reader{stream};
    auto stats = reader.verify(root.board, root.clock);
    cert::check(root.board.side == 1, "expected Black to move");
    cert::check(prefix.path.size() + stats.height <= 512, "combined length");
    // Conservative cross-boundary check, including positions where an
    // en passant flag may have expired during reversible play.
    std::unordered_set<std::string> previous;
    for (const auto &p : prefix.path)
        previous.insert(cert::identity(p).substr(0, 65));
    for (const auto &[id, ignored] : reader.states)
        cert::check(!previous.contains(id.substr(0, 65)), "prefix repetition");
    auto elapsed = std::chrono::steady_clock::now() - start;
    std::cout << "black," << prefix.path.size() << ',' << stats.size << ','
              << reader.states.size() << ',' << reader.choices << ','
              << stats.height << ',' << reader.maxQuiet << ','
              << std::chrono::duration<double>(elapsed).count() << '\n';
} catch (const std::exception &e) {
    std::cerr << e.what() << '\n';
    return 1;
}
