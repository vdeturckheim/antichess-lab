// Join 36 older strategies to the three new streams under one legal prefix.
#define G6_LIBRARY
#include "replay.cpp"
#define main unused_json_main
#include "json.inc"
#undef main
#include <map>
using namespace cert;
std::map<std::string,std::string> files;
int cuts=0,old=0;
void cover(Position p,std::string key,int clock,Position lastReset) {
  auto id=cert::identity(p);
  if(files.contains(key)){
    check(p.side==0 && clock<=1,"unexpected turn or clock");
    auto file=files.at(key);files.erase(key);
    std::ifstream in(file);
    check(bool(in),"missing strategy");
    if(file.ends_with(".json")){
      std::string s;
      check(bool(getline(in,s))&&in.peek()==EOF,"bad json");
      ::Replay r{s,{}};
      if(clock)r.path.push_back(lastReset);
      check(r.check(p,clock)&&r.json.empty(),"not a White win");
      ++old;
    }else{
      partial=file.ends_with(".cut");
      if(partial){check(clock==0,"table strategy not fresh");++cuts;}
      else ++old;
      prefix.clear();
      if(clock){
        lastReset.ep=-1;
        prefix=cert::identity(lastReset);
      }
      cert::Replay r{in};
      r.verify(p,clock);
    }
    return;
  }
  auto moves=legal(p);
  check(moves.count>0 && key.size()<24,"missing strategy or terminal");
  if(key=="e2e4")std::cout<<"Black replies: "<<moves.count<<"\n";
  if(p.side==0){
    std::string want=key.empty()?"e2e4":key.ends_with("d7c5")?"b4c5":
      key.ends_with("e7d5")?"e4d5":key.ends_with("e7f5")?"e4f5":"";
    for(int i=0;i<moves.count;i++){
      auto m=moves.items[i];
      if(code(m)!=want)continue;
      check(zero(p,m),"expected pawn move");
      auto next=play(p,m);cover(next,key+want,0,next);return;
    }
    throw std::runtime_error("illegal or absent White choice");
  }
  check(clock==0,"Black turn must be fresh");
  for(int i=0;i<moves.count;i++){
    auto m=moves.items[i];cover(play(p,m),key+code(m),zero(p,m)?0:1,p);
  }
}
int main(){
  target=0;coinductive=false;requireWin=true;
  std::ifstream plan("plan"),paths("paths");
  std::string name,key,row;
  while(plan>>name>>key)check(files.emplace(key,name).second,"duplicate");
  while(getline(paths,row)){
    std::istringstream f(row);f>>name;if(name!="white")continue;
    key.clear();while(f>>name)key+=name;
    check(files.emplace(key,"streams/"+key+".cut").second,"duplicate cut");
  }
  auto p=parse("4kb1r/3nnp1p/P3p1p1/8/1P6/8/R2KPPPP/2B2BNR w - - 0 12");
  cover(p,"",0,p);
  check(files.empty() && old==36 && cuts==3,"incomplete cover");
  std::cout<<old<<" terminal strategies and "<<cuts<<" conditional strategies\n";
}
