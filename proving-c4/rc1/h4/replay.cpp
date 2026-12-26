#include "./strategy.hpp"
int main(int argc,char**argv)try{
 using namespace cert;
 if (argc==2) {detail.open(argv[1]);check(bool(detail),"cannot write detail");detail<<"white_move,black_reply,expanded,max_plies\n";}
 auto p=parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1");
 std::istringstream line(
  "c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5a2 a1a2 f8c5 "
  "c2h7 c5f2 h7g7 f2e1 g7h8 e1d2 h8g8 d2c1 g8e8 c1b2 a2b2 a7a5 e8e6 f7e6 e2e4 a5a4 "
  "b2b3 a4b3 b5b6 c7b6 f1a6 b8a6 g1e2 b3b2 h1c1 b2c1n e2c1 c8d7 c1e2 a8c8 e2g3 c8f8 h2h4");
 int clock=0;
 for(std::string u;line>>u;){
  auto l=legal(p);int j=0;while(j<l.count&&code(l.items[j])!=u)++j;
  if(j==l.count)throw std::runtime_error("illegal prefix "+u);
  auto m=l.items[j];clock=zero(p,m)?0:clock+1;p=play(p,m);
 }
 check(p.ep==23 && !p.squares[30],"unexpected en passant");
 p.ep=-1; // h2-h4 with no Black pawn on g4
 prefix=identity(p);auto replies=legal(p);
 check(prefix==identity(parse("5r2/3b4/np2p3/8/4P2P/6N1/6P1/8 b - - 0 23"))&&clock==0&&replies.count==25,"wrong root");
 std::cout<<"black_move,bound,type,expanded,states,choices,max_plies,max_quiet,frontier,backedges\n";
 for(int i=0;i<replies.count;++i){
  auto m=replies.items[i];auto u=code(m);auto q=play(p,m);
  for(target=0;target<2;++target){
   requireWin=target==1&&u=="d7a4";
   std::string side=target?"black":"white";std::string path="streams/"+u+"-"+side;
   std::ifstream input(path+".dag");partial=!input;
   coinductive=false; if(partial){input.open(path+".cut");if(!input){coinductive=true;input.open(path+".hold");if(!input)continue;}}
   check(!requireWin||!coinductive,"win cycles");
   Replay r{input};auto st=r.verify(q,zero(p,m)?0:1);
   check(st.height<=512 && (coinductive||zero(p,m)||st.quiet<=98),"root clock");
   std::string digits;
   for(auto n=st.size;n;n/=10)digits.insert(digits.begin(),char(48+n%10));
   std::cout<<u<<','<<side<<','<<(requireWin?"win-if-wdl":coinductive?"hold-if-wdl":r.frontier.empty()?"win":"nonloss-if-wdl")<<','<<(coinductive?"":digits)<<','
     <<r.states.size()<<','<<r.choices<<','<<(coinductive?"":std::to_string(st.height))<<','<<(coinductive?"":std::to_string(r.maxQuiet))<<','<<r.frontier.size()<<','<<r.backedges<<'\n';
  }
 }
}catch(std::exception&e){std::cerr<<e.what()<<"\n";return 1;}
