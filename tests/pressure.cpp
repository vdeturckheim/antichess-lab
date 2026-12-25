#include "../src/pressure.hpp"
#include "../src/fen.hpp"
#include "../src/proof.hpp"
using namespace anti;
int main(int argc, char **argv) {
  if (argc < 4)
    return 1;
  unsigned budget = std::stoul(argv[1]), cost = std::stoul(argv[2]),
           slack = std::stoul(argv[3]);
  unsigned policy = argc > 4 ? std::stoul(argv[4]) : 0;
  if (policy > 6 || !budget || budget > 1000000000 || cost > 1024)
    return 1;
  Pressure p;
  Dfpn d;
  std::string fen;
  while (std::getline(std::cin, fen)) {
    auto pos = parse(fen);
    auto b = Board(pos);
    std::istringstream in(fen);
    std::string field;
    int clock = 0;
    in >> field >> field >> field >> field >> clock;
    auto start = std::chrono::steady_clock::now();
    if (cost)
      p.solve(b, budget, cost, slack, policy);
    else
      d.solve(b, budget, 1);
    auto nodes = cost ? p.storage.get() : d.storage.get();
    unsigned count = cost ? p.used : std::min(budget, d.used.load());
    auto expanded = cost ? p.worker.expanded
                         : 1 + (d.workers.empty() ? 0 : d.workers[0].expanded);
    Verifier v{{nodes, count}};
    std::ostringstream out;
    char result = '?';
    if (nodes->solved()) {
      try {
        v.check(0, pos, clock, out);
        result = nodes->proof ? 'L' : 'W';
      } catch (DrawRisk &) {
        v.checked = 0;
      }
    }
    auto ms = std::chrono::duration<double, std::milli>(
                  std::chrono::steady_clock::now() - start)
                  .count();
    std::cout << policy << "," << cost << "," << slack << "," << result << ","
              << ms << "," << expanded << "," << count << "," << v.checked
              << std::endl;
  }
}
