// Aggregate the Lichess monthly export. No account identifiers are written.
#include <algorithm>
#include <array>
#include <cmath>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <map>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>
using namespace std;
struct Game {
  string w,b,result,variant,time,termination;
  int we=0,be=0;
  bool bot=false,custom=false;
  vector<string> moves;
};
struct Tally {
  long games=0,wins=0,draws=0;
  void add(int score){games++;wins+=score==1;draws+=score==0;}
  double rate() const {return games?100.*wins/games:0;}
};
struct Pair {
  Tally chosen,other;
  void add(bool on,int score){(on?chosen:other).add(score);}
};
using Count=map<string,long>;
struct Item {
  long train=0;
  Count options;
  string pick;
  map<string,Pair> view;
};
map<string,map<string,Item>> plan;
map<string,map<string,Pair>> within;
map<string,long> stats;
map<string,Count> freq;
map<string,vector<string>> order;
string month;
map<string, pair<long, Tally>> tree;
map<string, Tally> stages;
bool testing=false;
ofstream flow("flow.csv"),ranking("coverage.csv"),rates("rates.csv"),paired("paired.csv");
const map<string,string> black={{"d4","e5"},{"d3","g5"},{"e4","b5"}};
const vector<string> script={"Qg4","Bxg4","Kd1","Bxd1","a4","Bxc2","Na3","Bxa4","b3","Bxb3","Nc2","Bxc2","Rxa7","Rxa7","Bd3","Bxd3","Ne2","Bxe2","Rf1","Bxf1","f3","Bxg2","d3","Bxf3","Ba3","Rxa3","h3","Rxd3","h4","Rxe3","h5","Bxh5"};
void freeze(){
  for(auto side:{"Black","White"}){
    auto &items=plan[side];auto &keys=order[side];
    if(items.size()!=20) throw runtime_error("expected 20 starting moves");
    for(auto &[key,x]:items){
      long best=0;
      for(auto &[m,n]:x.options) if(n>best){best=n;x.pick=m;}
      keys.push_back(key);
    }
    stable_sort(keys.begin(),keys.end(),[&](auto &a,auto &b){return items.at(a).train>items.at(b).train;});
  }
  testing=true;
}
void accept(Game &g){
  if(g.variant!="Antichess")throw runtime_error("wrong variant");
  stats["total"]++;
  if(g.bot){stats["bot"]++;return;}
  if(g.custom){stats["custom"]++;return;}
  if(g.moves.size()<2){stats["short"]++;return;}
  if(g.result!="1-0"&&g.result!="0-1"&&g.result!="1/2-1/2"){stats["unfinished"]++;return;}
  if(!g.we||!g.be){stats["unrated"]++;return;}
  stats["eligible"]++;
#ifdef DEPTH_STUDY
  extra(g);
#endif
  string a=g.moves[0],b=g.moves[1],c=g.moves.size()>2?g.moves[2]:"";
  int white=g.result=="1-0"?1:g.result=="0-1"?-1:0;
  bool close=abs(g.we-g.be)<=50;
  auto compare=[&](string side,string key,bool on,bool iswhite){
    if(!testing)return;
    int score=iswhite?white:-white;
    auto &v=plan[side][key].view;
    v["all"].add(on,score);
    if(close){
      v["close"].add(on,score);
      v[(iswhite?g.we:g.be)<1500?"under1500":(iswhite?g.we:g.be)<2000?"1500to1999":"2000plus"].add(on,score);
      if(g.termination=="Normal")v["normal"].add(on,score);
      auto &user=iswhite?g.w:g.b;
      if(!user.empty()&&user!="?")within[side+"/"+key][user].add(on,score);
    }
  };
  if(a=="e3" && b=="b5") {
    string line;
    for(size_t i=0;i<g.moves.size()&&i<10;++i){
      if(i)line+=" ";
      line+=g.moves[i];
      if(!testing)++tree[line].first;
      else if(close)tree[line].second.add(white);
    }
  }
  compare("fixed","White-e3",a=="e3",true);
  if(black.count(a))compare("fixed","Black-"+a,b==black.at(a),false);
  if(black.count(a))compare("fixed","Black-three",b==black.at(a),false);
  compare("fixed","Black-three-coverage",black.count(a),false);
  if(a=="e3"){
    bool entry=b=="d5"||b=="d6";
    compare("fixed","White-script-coverage",entry,true);
    if(entry&&!c.empty()){
      compare("fixed","White-Qg4",c=="Qg4",true);
      if(testing){
        size_t n=0;while(n<script.size()&&n+2<g.moves.size()&&g.moves[n+2]==script[n])++n;
        for(size_t k=1;k<=n;++k)stages[to_string(k)].add(white);
        if(n==script.size()){stats["full_script"]++;stats["full_wins"]+=white==1;}
      }
    }
  }
  for(bool w:{false,true}){
    if(w&&a!="e3")continue;
    string side=w?"White":"Black",key=w?b:a,move=w?c:b;
    if(!testing){
      auto &x=plan[side][key];x.train++;
      if((w?g.we:g.be)>=2000&&!move.empty())x.options[move]++;
      continue;
    }
    auto &x=plan.at(side).at(key);
    freq[side][key]++;
    if(move.empty())continue;
    compare(side,key,move==x.pick,w);
    auto &keys=order[side];
    if(find(keys.begin(),keys.begin()+4,key)!=keys.begin()+4)
      compare("fixed",side+"-top4",move==x.pick,w);
  }
}
void finish(){
  if(month.empty())return;
  flow<<month;
  for(string s:{"total","bot","custom","short","unfinished","unrated","eligible"})flow<<','<<stats[s];
  flow<<'\n';
  if(testing)cerr<<"complete paired line "<<stats["full_script"]<<" wins "<<stats["full_wins"]<<'\n';
  stats.clear();
}
void output(){
  ofstream lines("lines.csv"),progress("progress.csv");
  lines<<"san,train,test_close,white_wins,draws\n";
  for(auto &[k,v]:tree)if(v.first>=200)lines<<k<<','<<v.first<<','<<v.second.games<<','<<v.second.wins<<','<<v.second.draws<<'\n';
  progress<<"plies_after_opening,games,white_wins,draws\n";
  for(int i=1;i<=32;++i){auto t=stages[to_string(i)];progress<<i<<','<<t.games<<','<<t.wins<<','<<t.draws<<'\n';}
  ranking<<"side,rank,opponent_move,training_games,reply,expert_count,test_games,cumulative_test,test_total\n";
  for(auto &[side,keys]:order){
    long total=0,cum=0;int rank=0;
    for(auto &k:keys)total+=freq[side][k];
    for(auto &k:keys){
      auto &x=plan[side][k];cum+=freq[side][k];
      ranking<<side<<','<<++rank<<','<<k<<','<<x.train<<','<<x.pick<<','<<x.options[x.pick]<<','<<freq[side][k]<<','<<cum<<','<<total<<'\n';
    }
  }
  rates<<"side,key,slice,played,games,wins,draws,win_pct\n"<<fixed<<setprecision(3);
  for(auto &[side,items]:plan)for(auto &[key,x]:items)for(auto &[group,p]:x.view)
    for(int on:{1,0}){
      auto &t=on?p.chosen:p.other;
      rates<<side<<','<<key<<','<<group<<','<<on<<','<<t.games<<','<<t.wins<<','<<t.draws<<','<<t.rate()<<'\n';
    }
  paired<<"comparison,accounts,mean_chosen_pct,mean_other_pct,mean_difference_pp\n"<<fixed<<setprecision(3);
  for(auto &[key,users]:within){
    long n=0;double x=0,y=0;
    for(auto &[id,p]:users)if(p.chosen.games&&p.other.games){n++;x+=p.chosen.rate();y+=p.other.rate();}
    if(n)paired<<key<<','<<n<<','<<x/n<<','<<y/n<<','<<(x-y)/n<<'\n';
  }
}
int main(){
  ios::sync_with_stdio(false);cin.tie(nullptr);
  flow<<"month,records,bot,custom,short,unfinished,unrated,eligible\n";
  Game g;string s;bool open=false;
  auto flush=[&](){if(open)accept(g);open=false;g=Game{};};
  while(getline(cin,s)){
    if(s.empty())continue;
    if(s.starts_with("@month ")){flush();finish();month=s.substr(7);if(month=="2026-11")freeze();continue;}
    if(s[0]=='['){
      if(s.starts_with("[Event ")){flush();open=true;}
      auto i=s.find('"'),j=s.rfind('"');
      if(i==string::npos||j<=i)throw runtime_error("malformed header");
      string key=s.substr(1,i-2),v=s.substr(i+1,j-i-1);
      if(key=="White")g.w=v;
      if(key=="Black")g.b=v;
      if(key=="WhiteElo")g.we=atoi(v.c_str());
      if(key=="BlackElo")g.be=atoi(v.c_str());
      if(key=="Variant")g.variant=v;
      if(key=="Result")g.result=v;
      if(key=="Termination")g.termination=v;
      if(key=="FEN"|| (key=="SetUp"&&v=="1"))g.custom=true;
      if((key=="WhiteTitle"||key=="BlackTitle")&&v=="BOT")g.bot=true;
    }else{
      size_t i=0;
      while(g.moves.size()<34&&(i=s.find_first_not_of(" \t\r",i))!=string::npos){
        if(s[i]=='{'){i=s.find('}',i);if(i==string::npos)throw runtime_error("comment");++i;continue;}
        size_t j=s.find_first_of(" \t\r",i);
        auto m=s.substr(i,j-i);i=j;
        if(m.empty()||isdigit((unsigned char)m[0])||m[0]=='*'||m[0]=='$')continue;
        if(m[0]=='(')throw runtime_error("variation");
        while(!m.empty()&&string("?!+#").find(m.back())!=string::npos)m.pop_back();
        g.moves.push_back(m);
#ifndef DEPTH_STUDY
        if(g.moves.size()>=3&&(g.moves[0]!="e3"||(g.moves[2]!="Qg4"&&(g.moves[1]!="b5"||g.moves.size()>=10))))break;
#endif
      }
    }
  }
  flush();finish();if(!testing)return 1;output();
#ifdef DEPTH_STUDY
  report_depth();
#endif
}
