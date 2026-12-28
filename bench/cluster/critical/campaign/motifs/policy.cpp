// Learn choices only. All labels come from strategy witnesses, never timeouts.
#define OVERLAP_HISTORY
#define REPLAY_SUBTREE
#include "proving-c4/kd8/candidates/prefix.hpp"
#include <array>
#include <cmath>
#include <unordered_set>
#include <iomanip>
using X=array<double,26>;
X w{};
double dot(const X& x){double s=0;for(int i=0;i<26;i++)s+=w[i]*x[i];return s;}
X features(Position p,Move m){
    X f{};
    f[kind(p.squares[m.from])]=1;
    f[7+kind(p.squares[m.to])]=1;
    f[14]=!!m.promotion;
    f[15]=abs(int(m.from%8)-int(m.to%8))/7.;
    f[16]=((int(m.to/8)-int(m.from/8))*(p.side?-1:1))/7.;
    int side=p.side;
    p=play(p,m);
    auto a=legal(p);
    f[17]=log1p(a.count);
    f[18]=a.count==1;
    f[19]=!a.count;
    int take=0;
    for(int i=0;i<a.count;i++){
        auto r=a.items[i];
        take+=r.to==m.to;
        if(p.squares[r.to]||(kind(p.squares[r.from])==Pawn&&r.to==p.ep))f[20]=1;
    }
    f[21]=take>0;
    f[22]=take>0&&take==a.count;
    int n=0;
    while(a.count==1 && n<8){
        auto r=a.items[0];
        f[23]+=(p.side==side?-1:1)*int(p.squares[r.to]!=0);
        p=play(p,r);a=legal(p);++n;
    }
    f[24]=n/8.;
    f[25]=(side==p.side?1:-1)*log1p(a.count);
    return f;
}
unordered_set<string> seen;
long decisions=0,roots=0,correct=0,forced=0,offers=0;
double chance=0,baseline=0;
bool evaluating=false;
void visit(const Position& p,string_view json,bool root){
    if(!json.starts_with("{\"outcome\":\"win\",\"children\":[{\"move\":\""))return;
    if(evaluating&&!root)return;
    auto moves=legal(p);
    if(moves.count<2)return;
    if(!evaluating){
        if(count_if(p.squares,p.squares+64,[](auto v){return v!=0;})<10)return;
        string id((const char*)p.squares,64);id+=char(p.side);id+=char(p.ep);
        if(hash<string>{}(id)%4 || !seen.insert(id).second)return;
    }
    auto at=json.find("\"move\":\"")+8;
    auto label=json.substr(at,json.find('"',at)-at);
    vector<X> xs;
    vector<double> s;
    int target=-1;
    for(int i=0;i<moves.count;i++){
        auto m=moves.items[i];
        if(Replay::uci(m)==label)target=i;
        xs.push_back(features(p,m));
        s.push_back(dot(xs.back()));
    }
    if(target<0)throw runtime_error("missing witness");
    ++decisions;
    auto best=max_element(s.begin(),s.end())-s.begin();
    if(evaluating){
        correct+=best==target;
        chance+=1./moves.count;
        int ties=0,minimum=MaxMoves+1;
        for(int i=0;i<moves.count;i++){
            int n=legal(play(p,moves.items[i])).count;
            if(n<minimum){minimum=n;ties=0;}
            ties+=n==minimum;
        }
        if(legal(play(p,moves.items[target])).count==minimum)baseline+=1./ties;
        return;
    }
    forced+=xs[target][18];offers+=xs[target][22];
    double sum=0,peak=s[best];
    for(auto& v:s)sum+=(v=exp(v-peak));
    double rate=0.04/sqrt(1+decisions/5000.);
    for(size_t i=0;i<s.size();i++){
        double d=rate*((int(i)==target)-s[i]/sum);
        for(int j=0;j<26;j++)w[j]+=d*xs[i][j];
    }
}
void inspect(const Position& p,string_view json,int,const vector<Position>& path,bool){
    if(path.size()==6)visit(p,json,true);
}
int main(int argc,char**argv)try{
    if(argc!=3)return 2;
    string mode=argv[1],k,json,row;
    if(mode!="train"){
        ifstream model(argv[2]);
        for(auto& v:w)if(!(model>>v))return 2;
    }
    if(mode=="rank"){
        while(getline(cin,k,'\t')&&getline(cin,row)){
            auto p=parse(row);auto a=legal(p);
            if(a.count<2)continue;
            for(int i=0;i<a.count;i++){
                auto m=a.items[i];auto f=features(p,m);
                cout<<k<<'\t'<<k+Replay::uci(m)<<'\t'<<setprecision(12)<<dot(f)<<'\t'<<legal(play(p,m)).count<<'\n';
            }
        }
        return 0;
    }
    evaluating=mode=="test";
    if(!evaluating&&mode!="train")return 2;
    ifstream inputs(argv[2]);
    while(getline(cin,k,'\t')){
        if(!getline(cin,json))return 3;
        Prefix p{};
        if(evaluating){
            p.board=parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1");
            if(k.size()!=25||!k.starts_with("xc2c4b7b5c4b5d7d6"))return 4;
            for(int i=1;i<25;i+=4)p=p.next(k.substr(i,4));
        }else{
            string id;
            if(!getline(inputs,id,'\t')||!getline(inputs,row)||id!=k||!k.starts_with("e2e3"))return 5;
            p.board=parse(row);istringstream fen(row);
            for(int j=0;j<4;j++)fen>>id;
            if(!(fen>>p.clock))return 6;
        }
        Replay r{json};r.path=p.path;if(evaluating)r.inspect=inspect;else r.visitSubtree=visit;
        bool win=r.check(p.board,p.clock);
        if(!r.json.empty()||(evaluating&&!win))return 7;
        ++roots;
    }
    if(!decisions)return 8;
    if(!evaluating)for(auto v:w)cout<<setprecision(17)<<v<<'\n';
    cerr<<"roots "<<roots<<" decisions "<<decisions;
    if(evaluating)cerr<<" top1 "<<correct<<" fewestReplies "<<baseline<<" uniform "<<chance;
    else cerr<<" forced "<<forced<<" compulsoryOffer "<<offers;
    cerr<<'\n';
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
