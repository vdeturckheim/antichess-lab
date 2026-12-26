#define CERT_LIBRARY
#define CERT_WIDE
#define CERT_EXACT_QUIET
#include "../../../bench/hard-search/check-dag.cpp"
#include "../path.hpp"
#include <map>

struct Node {
  std::map<std::string,Node> next;
  int id = 0;
};
void verify(const Node &node, Path p, const std::string &dir) {
  if (node.id) {
    check(node.next.empty() && !p.clock, "bad boundary");
    std::ifstream in(dir+"/"+std::to_string(node.id)+".dag");
    check(bool(in), "file");
    Replay r{in};
    auto stats=r.verify(p.pos,p.clock);
    std::string digits;
    for(auto v=stats.size;v;v/=10)
      digits.insert(digits.begin(),char('0'+v%10));
    std::cout<<node.id<<','<<digits<<','<<r.states.size()<<','<<r.choices
             <<','<<stats.height<<','<<r.maxQuiet<<'\n';
    return;
  }
  check(node.next.size()==(p.pos.side ? 1 : legal(p.pos).count), "missing move");
  for (const auto &[move,child] : node.next) {
    auto q=p;
    q.advance(move);
    verify(child,q,dir);
  }
}

int main(int argc,char **argv) try {
  check(argc==2,"directory");
  Path p{parse("r1b5/8/np2p3/8/4P3/8/6PP/2N5 b - - 0 20")};
  p.follow("c8d7 c1e2 a8c8 e2g3 c8f8 g3h1 d7b5 h1f2 f8f2 h2h3 f2g2 e4e5 g2g4 h3g4");
  Node root;
  std::ifstream file("lines.tsv");
  std::string line;
  int id=0;
  while(std::getline(file,line)){
    auto at=line.find('\t');
    check(at!=std::string::npos,"tab");
    auto q=p;
    std::istringstream moves(line.substr(0,at));
    auto *node=&root;
    std::unordered_set<std::string> visited;
    for(std::string u;moves>>u;){
      check(visited.insert(identity(q.pos)).second,"cycle");
      q.advance(u);
      node=&node->next[u];
    }
    check(!node->id && identity(q.pos)==identity(parse(line.substr(at+1))),"leaf");
    node->id=++id;
  }
  check(id==7,"coverage");
  verify(root,p,argv[1]);
} catch(const std::exception &e){
  std::cerr<<e.what()<<'\n';
  return 1;
}
