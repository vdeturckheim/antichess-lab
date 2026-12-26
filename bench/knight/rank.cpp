// Evaluate plans after a capped White DFPN. Scores are search heuristics.
// Only a separate complete extraction and replay can establish a result.
#include <algorithm>
#define HARD_SEED
#define HARD_CLOSED
#define HARD_FREEZE
// discount.cpp also wraps the reference solver, so a separate build script
// renames its outer entry point instead.
#include "reference.hpp"

int main(int argc, char **argv) {
  if(argc!=5)return 2;
  std::string fen;
  std::getline(std::cin,fen);
  auto p=parse(fen);
  if(p.side)return 2;
  U cap=std::stoul(argv[1]),bits=std::stoul(argv[2]);
  Discount d(cap,bits,6,std::stoul(argv[4]),0,100);
  d.k=1;
  d.closedBits=bits;
  d.closed.reset(new CacheEntry[1u<<bits]{});
  d.order=std::stoul(argv[3]);
  d.search(1,Board(p),infinity,infinity,0,0);
  auto &n=d.nodes[1];
  for(U a=n.head;a;a=d.arcs[a].next){
    auto &v=d.nodes[d.arcs[a].dest];
    if(v.dn==infinity)continue;
    U wins=0,total=v.pending,peak=0;
    std::string key="-";
    for(U b=v.head;b;b=d.arcs[b].next){
      const auto &r=d.nodes[d.arcs[b].dest];
      ++total;
      if(r.pn==0)++wins;
      if(r.pn>peak){peak=r.pn;key=uci(d.arcs[b].move);}
    }
    std::cout << uci(d.arcs[a].move)<<' '<<total-wins<<' '<<total<<' '
              <<v.dn<<' '<<v.pn<<' '<<peak<<' '<<key<<' '<<d.expanded<<'\n';
  }
}
