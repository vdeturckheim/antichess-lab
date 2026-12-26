#define main parent_check
#include "../verify.cpp"
#undef main

int main() try {
  Path start{parse("r1b5/8/np2p3/8/4P3/8/6PP/2N5 b - - 0 20")};
  start.follow("c8d7 c1e2 a8c8 e2g3 c8f8 g3h1 d7b5 h1f2 f8f2 h2h4 f2g2 e4e5 g2g5 h4g5");
  check(start.clock==0 && identity(start.pos)==identity(parse(
    "8/8/np2p3/1b2P1P1/8/8/8/8 b - - 0 27")), "race start");
  std::ifstream in("starts.tsv");
  std::string row;
  int id=0;
  std::cout<<"id,bishop,promotion,outcome,tree,states,choices,plies,quiet\n";
  for (std::string move : {"b5c6","b5d7","b5a4","b5c4","b5e2","b5f1"}) {
    auto p=start;
    p.advance(move);
    p.advance("g5g6",1);
    p.advance("b6b5");
    p.advance("g6g7",1);
    p.advance("b5b4");
    for (char promo : std::string("nbrqk")) {
      auto q=p;
      q.advance(std::string("g7g8")+promo,5);
      check(bool(std::getline(in,row)) && row.starts_with("2"+move+"g5g6b6b5g6g7b5b4g7g8"+promo+"\t") &&
            q.clock==0 && identity(q.pos)==identity(parse(row.substr(row.find('\t')+1))), "input");
      std::cout<<++id<<','<<move<<','<<promo<<',';
      std::ifstream f("streams/"+std::to_string(id)+".dag");
      if (promo=='k') {
        check(!f, "unexpected king certificate");
        std::cout<<"unknown,0,0,0,0,0\n";
        continue;
      }
      check(bool(f),"stream");
      Replay r{f};
      auto stats=r.verify(q.pos,0);
      std::cout<<"win,"<<stats.size<<','<<r.states.size()<<','<<r.choices<<','
               <<stats.height<<','<<r.maxQuiet<<'\n';
    }
  }
  check(in.peek()==EOF,"trailing data");
} catch(const std::exception &e) {
  std::cerr<<e.what()<<'\n';
  return 1;
}
