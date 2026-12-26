// Audit a SAN score against the Lab's independent array move generator.
#include "../../src/fen.hpp"
#include <iostream>
#include <set>
using namespace anti;
using namespace std;
const string pieces=" PNBRQK";
string sq(int x){return {char('a'+x%8),char('1'+x/8)};}
string san(Position p, Moves &ms,Move m){
 auto k=kind(p.squares[m.from]);string s;
 bool take=p.squares[m.to]||(k==Pawn&&p.ep==m.to);
 if(k==Pawn){if(take)s+=sq(m.from)[0];}
 else{
   s+=pieces[k];bool need=false,file=false,rank=false;
   for(int i=0;i<ms.count;i++){
     auto n=ms.items[i];
     if(n.to!=m.to||n.from==m.from||kind(p.squares[n.from])!=k)continue;
     need=true;file|=n.from%8==m.from%8;rank|=n.from/8==m.from/8;
   }
   if(need&&(!file||rank))s+=sq(m.from)[0];
   if(file)s+=sq(m.from)[1];
 }
 if(take)s+='x';
 s+=sq(m.to);if(m.promotion){s+='=';s+=pieces[m.promotion];}return s;
}
string placement(Position p){
 string s;
 for(int r=7;r>=0;r--){if(r!=7)s+='/';int n=0;
 for(int f=0;f<8;f++){int b=p.squares[r*8+f];if(!b){n++;continue;}
 if(n)s+=char('0'+n);n=0;char c=pieces[kind(b)];s+=color(b)?char(tolower(c)):c;}
 if(n)s+=char('0'+n);}return s;
}
int main(int argc,char **argv){
 set<string> selected;
 for(int i=1;i<argc;i++)selected.insert(argv[i]);
 string line;
 while(getline(cin,line)){
  if(line.empty())continue;
  istringstream in(line);string id,m;in>>id;
  auto p=parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1");
  int ply=0,clock=0;
  bool ended=false;
  while(in>>m){
   auto ms=legal(p);
   if(m=="1-0"||m=="0-1"||m=="*"){
     cout<<id<<' '<<ply+1<<" end "<<placement(p)<<" "<<ms.count<<'\n';
     if(m!="*"&&(ms.count!=0||m!=(p.side?"0-1":"1-0")))throw runtime_error("terminal "+id);
     ended=true;
     if(in>>m)throw runtime_error("trailing moves");
     break;
   }
   while(!m.empty()&&string("+#!?").find(m.back())!=string::npos)m.pop_back();
   cout<<id<<' '<<++ply<<' '<<m<<' '<<placement(p)<<' '<<ms.count;
   int j=-1;
   for(int i=0;i<ms.count;i++){
    string name=san(p,ms,ms.items[i]);if(name==m)j=i;
    if(ms.count<=10)cout<<' '<<name;
   }
   cout<<endl;
   if(j<0)throw runtime_error("illegal "+m+" in "+id);
   auto m0=ms.items[j];clock=(kind(p.squares[m0.from])==Pawn||p.squares[m0.to])?0:clock+1;
   p=play(p,m0);
   auto key=id+"-"+to_string(ply);
   if(selected.erase(key)){
     auto replies=legal(p);
     for(int i=0;i<replies.count;i++){
       auto a=replies.items[i];
       auto q=play(p,a);
       int h=kind(p.squares[a.from])==Pawn||p.squares[a.to]?0:clock+1;
       cerr<<key<<"-"<<sq(a.from)<<sq(a.to);
       if(a.promotion)cerr<<char(tolower(pieces[a.promotion]));
       cerr<<"\t"<<placement(q)<<" "<<(q.side?"b":"w")<<" - "
           <<(q.ep<0?"-":sq(q.ep))<<" "<<h<<" "<<((ply+1)/2+1)<<endl;
     }
   }
  }
  if(!ended)throw runtime_error("missing result");
 }
 if(!selected.empty())throw runtime_error("missing case");
}
