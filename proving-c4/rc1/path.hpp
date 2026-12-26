using namespace cert;
struct Path {
  Position pos;
  int clock = 0;
  void advance(std::string uci, int count = 0) {
    auto moves = legal(pos);
    check(!count || moves.count == count, "branch count");
    for (int i = 0; i < moves.count; ++i) {
      auto m = moves.items[i];
      if (code(m) == uci) {
        clock = zero(pos,m) ? 0 : clock+1;
        pos = play(pos,m);
        return;
      }
    }
    throw std::runtime_error("illegal prefix " + uci);
  }
  void follow(std::string line) {
    std::istringstream moves(line);
    for (std::string u; moves >> u;)
      advance(u);
  }
};
