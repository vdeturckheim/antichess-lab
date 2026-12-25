// Two-pass CPU screening for a collection of independent antichess roots.
// Emit one canonical certificate or an explicit unknown per input line.
#include "fen.hpp"
#include "proof.hpp"
#include <numeric>
#include <random>
using namespace anti;

int main(int argc, char **argv) try {
  if (argc != 3 && (argc != 4 || std::string_view(argv[3]) != "pressure"))
    throw std::runtime_error(
        "usage: ranked slots keep_percent [pressure] < positions.tsv");
  auto requested = std::stoull(argv[1]);
  int keep = std::stoi(argv[2]);
  if (requested < 4096 || requested > 1000000000 || keep < 0 || keep > 100)
    throw std::runtime_error("invalid budget or percentage");
  unsigned slots = requested, scout = slots / 32;
  std::vector<Position> pos;
  std::vector<int> clocks;
  std::string line;
  while (std::getline(std::cin, line)) {
    auto tab = line.find('\t');
    std::string fen = tab == std::string::npos ? line : line.substr(tab + 1);
    pos.push_back(parse(fen));
    std::istringstream fields(fen);
    std::string word;
    int clock;
    if (!(fields >> word >> word >> word >> word >> clock) || clock < 0)
      throw std::runtime_error("invalid halfmove clock");
    clocks.push_back(clock);
  }
  if (pos.empty())
    return 0;
  int threads = 1;
#ifdef _OPENMP
  omp_set_max_active_levels(1);
  threads = std::min<size_t>(pos.size(), omp_get_max_threads());
#endif
  std::vector<Dfpn> workers(threads);
  std::vector<Pressure> weighted(threads);
  std::vector<std::string> output(pos.size());
  std::vector<unsigned> score(pos.size());
  std::vector<size_t> order(pos.size());
  std::iota(order.begin(), order.end(), 0);
  auto run = [&](unsigned budget) {
#pragma omp parallel for schedule(dynamic, 1) num_threads(threads)
    for (size_t k = 0; k < order.size(); ++k) {
      auto i = order[k];
      int id = 0;
#ifdef _OPENMP
      id = omp_get_thread_num();
#endif
      std::span<const Node> tree;
      if (argc == 4) {
        auto &p = weighted[id];
        p.solve(Board(pos[i]), budget, 6, 0, 3);
        tree = {p.storage.get(), p.used};
      } else {
        auto &engine = workers[id];
        engine.solve(Board(pos[i]), budget, 1);
        tree = {engine.storage.get(), std::min(engine.used.load(), budget)};
      }
      const Node &root = tree[0];
      score[i] = std::min(root.proof, root.disproof);
      if (!root.solved())
        continue;
      Verifier verifier{tree};
      std::ostringstream json;
      try {
        verifier.check(0, pos[i], clocks[i], json);
        output[i] = json.str();
      } catch (const DrawRisk &) {
      }
    }
  };
  run(scout);
  std::erase_if(order, [&](size_t i) { return !output[i].empty(); });
  // Same tie breaking as the first timed campaign trial.
  std::mt19937 rng(43);
  std::shuffle(order.begin(), order.end(), rng);
  std::stable_sort(order.begin(), order.end(),
                   [&](size_t i, size_t j) { return score[i] > score[j]; });
  order.erase(order.begin(), order.begin() + order.size() * (100 - keep) / 100);
  run(slots - scout);
  size_t proved = 0;
  for (auto &s : output) {
    if (s.empty())
      std::cout << "{\"outcome\":\"unknown\"}\n";
    else {
      std::cout << s << '\n';
      ++proved;
    }
  }
  std::cerr << "verified=" << proved << " inputs=" << pos.size()
            << " second_pass=" << order.size() << '\n';
} catch (const std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
