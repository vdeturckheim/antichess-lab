// Compile against the generated relative-weight DFPN variant.
// Input is the canonical TSV from check --positions. The output contains
// candidate trees only. Always run check on their complete opening paths.
#define main compact_single
#include "weighted.cpp"
#undef main

#include <charconv>
#include <thread>
#include <atomic>
#include <bit>

namespace {
struct Job {
    std::string key;
    Position pos;
    int clock;
    // 0 or 1 selects one target relative to the side to move. 2 tries both.
    unsigned target = 2;
    std::string certificate;
    uint64_t expanded = 0;
    std::exception_ptr error;
};
unsigned arg(std::string_view s, unsigned max) {
    unsigned n = 0;
    auto [p,e] = std::from_chars(s.begin(), s.end(), n);
    if (e != std::errc{} || p != s.end() || n == 0 || n > max)
        throw std::runtime_error("invalid numeric argument");
    return n;
}

void search(Job &job, unsigned cap) {
    const auto bits = std::clamp<unsigned>(std::bit_width(cap - 1), 12u, 18u);
    const unsigned begin = job.target == 2 ? 0 : job.target;
    const unsigned end = job.target == 2 ? 2 : begin + 1;
    for (unsigned pass = begin; pass < end; ++pass) {
        Compact c(cap, bits, 6, 0);
        c.target = unsigned(job.pos.side) ^ pass;
        c.cutoff = 96;
        c.visit(1, Board(job.pos), infinity, infinity, 0);
        job.expanded += c.expanded;
        if (!c.tree[1].solved() || c.tree[1].excluded()) continue;
        try {
            c.extract(1, 0);
            Shortcut repair{c.proof, {}};
            repair.walk(0, job.pos);
            std::ostringstream json;
            Verifier v{c.proof};
            v.check(0, job.pos, job.clock, json);
            if (v.checked) {
                job.certificate = json.str();
                return;
            }
        } catch (const DrawRisk &) {
            // A candidate with a risky history is never an answer.
        }
    }
}
}

int main(int argc, char **argv) try {
    const bool directed = argc == 4 && std::string_view(argv[3]) == "--directed";
    if (argc != 3 && !directed)
        throw std::runtime_error("usage: batch SLOTS_PER_PASS WORKERS [--directed]");
    unsigned cap = arg(argv[1], 100000000), workers = arg(argv[2], 256);
    std::vector<Job> jobs;
    std::string line;
    while (std::getline(std::cin, line)) {
        unsigned target = 2;
        if (directed) {
            // The sign orders search only. The checker derives the actual result.
            if (line.size() < 2 || (line[0] != '+' && line[0] != '-') || line[1] != 'x')
                throw std::runtime_error("expected + or - before the history");
            target = line[0] == '-' ? 1u : 0u;
            line.erase(0, 1);
        }
        auto tab = line.find('\t');
        if (tab == 0 || tab == line.npos) throw std::runtime_error("bad input");
        auto fen = line.substr(tab+1);
        std::istringstream row(fen);
        std::string word;
        int clock;
        if (!(row >> word >> word >> word >> word >> clock) || clock < 0)
            throw std::runtime_error("invalid clock");
        jobs.push_back({line.substr(0, tab), parse(fen), clock, target});
    }
    if (jobs.empty() || !std::cin.eof()) throw std::runtime_error("invalid jobs");
    std::atomic_size_t next{0};
    {
        std::vector<std::jthread> pool;
        for (unsigned i = 0; i < workers && i < jobs.size(); ++i)
            pool.emplace_back([&] {
                for (;;) {
                    auto index = next.fetch_add(1, std::memory_order_relaxed);
                    if (index >= jobs.size()) break;
                    try { search(jobs[index], cap); }
                    catch (...) { jobs[index].error = std::current_exception(); }
                }
            });
    }
    uint64_t expanded = 0;
    for (const auto &j : jobs) {
        if (j.error) std::rethrow_exception(j.error);
        if (!j.certificate.empty()) std::cout << j.key << '\t' << j.certificate << '\n';
        expanded += j.expanded;
    }
    std::cerr << expanded << '\n';
    return std::cout.flush() ? 0 : 1;
} catch (const std::exception &e) {
    std::cerr << e.what() << '\n';
    return 2;
}
