#define CERT_LIBRARY
#include "check-dag.cpp"
#include "../path.hpp"

int main() try {
  Path p{parse("r1b5/8/np2p3/8/4P3/8/6PP/2N5 b - - 0 20")};
  p.follow("c8d7 c1e2 a8c8 e2g1 d7a4 h2h4");
  auto q = p;
  q.follow("c8f8 h4h5");
  check(legal(p.pos).count == 27 && legal(q.pos).count == 27, "branch counts");
  std::string line;
  while (std::getline(std::cin,line)) {
    auto at = line.find(' ');
    check(at != std::string::npos, "manifest");
    std::ifstream in(line.substr(0,at));
    check(bool(in), "missing strategy");
    auto path = line.substr(at+1);
    auto node = p;
    node.follow(path);
    Replay r{in};
    auto stats = r.verify(node.pos,node.clock);
    std::cout << line.substr(0,line.find('/')) << ',' << path << ','
              << stats.size << ',' << r.states.size() << ',' << r.choices
              << ',' << stats.height << ',' << r.maxQuiet << '\n';
  }
} catch (std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
