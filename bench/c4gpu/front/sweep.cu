// Reuse the independent GPU search and compact extraction benchmark kernels.
#define ANTICHESS_INDEPENDENT_KERNELS_ONLY
#include "../../../tests/independent.cu"
#include "../../../src/fen.hpp"
using namespace anti;
struct Leaf { Position p; int clock; std::string key; };
struct Sink:std::streambuf { int overflow(int ch) override {return ch;} };
std::string uci(Move m) {
  std::string s{char('a'+m.from%8),char('1'+m.from/8),char('a'+m.to%8),char('1'+m.to/8)};
  if (m.promotion) s+=" pnbrqk"[m.promotion];
  return s;
}
int main(int argc,char**argv) try {
  if(argc!=4) throw std::runtime_error("sweep depth slots batch");
  int depth=std::stoi(argv[1]), budget=std::stoi(argv[2]), batch=std::stoi(argv[3]);
  if(depth<0||depth>10||budget<256||budget>262144||batch<128||batch%128||
     size_t(budget)*batch>310000000) throw std::runtime_error("invalid size");
  Tables *look; Board *input; State *states; Node *arena,*packed;
  size_t bytes=size_t(batch)*budget*sizeof(Node);
  check(cudaMalloc(&look,sizeof(Tables)));
  check(cudaMemcpy(look,&tables,sizeof(Tables),cudaMemcpyHostToDevice));
  check(cudaMalloc(&input,batch*sizeof(Board)));
  check(cudaMalloc(&states,batch*sizeof(State)));
  check(cudaMalloc(&arena,bytes));
  check(cudaMallocHost(&packed,bytes));
  std::vector<Board> boards(batch);
  std::vector<Leaf> leaves;
  size_t total=0, solved=0, rejected=0;
  auto start=Clock::now();
  auto flush=[&]{
    int n=leaves.size();if(!n)return;
    int blocks=(n+127)/128;
    for(int j=0;j<blocks*128;j++)boards[j]=Board(leaves[j%n].p);
    check(cudaMemcpy(input,boards.data(),blocks*128*sizeof(Board),cudaMemcpyHostToDevice));
    check(cudaMemset(states,0,blocks*128*sizeof(State)));
    independent<<<blocks,128>>>(input,states,arena,budget,look);
    check(cudaGetLastError());
    extract<<<blocks,128>>>(arena,packed,budget);
    check(cudaGetLastError());
    check(cudaDeviceSynchronize());
    Sink sink;std::ostream null(&sink);
    for(int j=0;j<n;j++){
      const auto &l=leaves[j];auto t=packed+size_t(j)*budget;
      if(!t->solved())continue;
      Verifier v{{t,size_t(budget)}};
      try{v.check(0,l.p,l.clock,null);}catch(const DrawRisk&){++rejected;continue;}
      ++solved;
      std::cout<<l.key<<'\t'<<((bool(l.p.side)==(!t->proof))?'B':'W')<<'\t'<<v.checked<<'\n';
    }
    total+=n;leaves.clear();std::cout.flush();
    std::cerr<<total<<','<<solved<<','<<rejected<<','<<std::chrono::duration<double>(Clock::now()-start).count()<<std::endl;
  };
  auto visit=[&](auto&& self,const Position &p,int clock,int d,std::string path)->void{
    auto l=legal(p);
    bool enemy=false;
    for(auto pc:p.squares)if(pc&&color(pc)!=p.side)enemy=true;
    if(!d||!enemy||!l.count){
      leaves.push_back({p,clock,std::move(path)});
      if(int(leaves.size())==batch)flush();
      return;
    }
    for(int i=0;i<l.count;i++){
      auto m=l.items[i];
      int next=(kind(p.squares[m.from])==Pawn||p.squares[m.to])?0:clock+1;
      self(self,play(p,m),next,d-1,path+uci(m));
    }
  };
  std::string key,fen;
  while(std::getline(std::cin,key,'\t')&&std::getline(std::cin,fen)){
    std::istringstream in(fen);int clock;std::string tmp;
    if(!(in>>tmp>>tmp>>tmp>>tmp>>clock))throw std::runtime_error("FEN");
    visit(visit,parse(fen),clock,depth,key);
  }
  flush();
  cudaFreeHost(packed);cudaFree(arena);cudaFree(input);cudaFree(look);cudaFree(states);
  return 0;
} catch(std::exception &e){std::cerr<<e.what()<<'\n';return 1;}
