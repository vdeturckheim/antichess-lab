#include <array>
// Stream certificates through the independent square-array verifier.
#define main replay_cli
#include "../../tests/replay.cpp"
#undef main
#include <map>
int main() {
  std::map<std::string, std::array<long, 3>> counts;
  std::string row;
  while (std::getline(std::cin, row)) {
    std::istringstream in(row);
    std::string material, id, policy, fen, proof;
    for (auto *field : {&material, &id, &policy, &fen, &proof})
      if (!std::getline(in, *field, '\t')) throw std::runtime_error("bad row");
    auto &a = counts[material + "," + policy];
    ++a[0];
    if (proof == "-") continue;
    Replay r{proof};
    if (!fen.ends_with(" w - - 0 1") || !r.check(parse(fen), 0) || !r.json.empty())
      throw std::runtime_error("failed replay");
    ++a[1];
    a[2] += r.nodes;
  }
  std::cout << "material,policy,eligible,verified,nodes\n";
  for (auto &[key, a] : counts)
    std::cout << key << ',' << a[0] << ',' << a[1] << ',' << a[2] << '\n';
}
