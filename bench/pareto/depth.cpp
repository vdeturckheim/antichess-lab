// Use the same export reader. Only the follow-up report is built here.
#include <array>
#include <tuple>
#include <algorithm>
#include <map>
#include <string>
#include <vector>
#include <iostream>
#include <fstream>
#include <cmath>
using namespace std;
struct Outcome{
  long train=0,n=0,w=0,d=0;
};
struct Prefix {
  map<string,Outcome> next;
  string best;
  long train=0;
};
map<string,Prefix> book;
struct Game;
void extra(const Game &g);
#define DEPTH_STUDY
long counts[11]{};
void report_depth();
#include "study.cpp"
void extra(const Game &g){
  bool close=abs(g.we-g.be)<=50;
  string line;
  for(int i=0;i<min<int>(10,g.moves.size());i++){
    auto &m=g.moves[i];
    if(testing&&close)counts[i+1]++;
    if(!testing){
      auto &p=book[line];
      ++p.next[m].train;++p.train;
    }else if(close&&book.contains(line)){
      auto &x=book[line].next[m];
      x.n++;x.w+=g.result=="1-0";x.d+=g.result=="1/2-1/2";
    }
    if(!line.empty())line+=' ';
    line+=m;
  }
}
void report_depth(){
  ofstream out("branches.csv"),mass("breadth.csv");
  out<<"prefix,move,train_games,nov_close,wins_white,draws\n";
  mass<<"plies,distinct_train,top4,top20,top100,total_close,unseen\n";
  for(auto &[line,x]:book) if(x.train>=300){
    for(auto &[m,y]:x.next)if(y.n||y.train)
      out<<line<<','<<m<<','<<y.train<<','<<y.n<<','<<y.w<<','<<y.d<<'\n';
  }
  for(int i=1;i<=10;i++){
    vector<tuple<long,string,long>> v;
    long total=0,seen=0;
    for(auto &[line,p]:book)if((line.empty()?0:1+count(line.begin(),line.end(),' '))==i-1)
      for(auto &[m,x]:p.next)if(x.train){
        v.emplace_back(-x.train,line+" "+m,x.n);seen+=x.n;
      }
    sort(v.begin(),v.end());
    mass<<i<<','<<v.size();
    for(size_t k:{4,20,100}){
      total=0;for(size_t j=0;j<min(k,v.size());++j)total+=get<2>(v[j]);
      mass<<','<<total;
    }
    mass<<','<<counts[i]<<','<<counts[i]-seen<<'\n';
  }
}
