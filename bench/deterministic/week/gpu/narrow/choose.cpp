// Rank two-ply expansions for proof search. No score is a certificate.
// Each legal reply contributes its own cost, even on a transposition.
#define ANTICHESS_BITS_LIBRARY
#include "../../shortcut/bits.cpp"
#include <cmath>
#include <fstream>
#include <map>
#include <sstream>
#include <string>
#include <string_view>
using namespace std;
namespace {
struct Observation {
    double price=1;
    int sign=0;
};
struct Job {
    string history;
    double weight;
    string board;
};
struct Estimate {
    double cost=0;
    vector<Job> requests;
};
constexpr double blocked=1e70;
map<string,Observation> evidence;
set<string> expanded;
size_t total=0;
string id(const Board &b){
    return string(reinterpret_cast<const char*>(&b),sizeof b);
}
// A full history can be expanded even if its position was seen elsewhere.
// A board match changes priority only. The root still needs exact replay.
Estimate score(const State& state,const string& key,int depth){
    require(++total<=3000000 && depth<=128);
    auto obs=evidence.find(key);
    if(obs!=evidence.end() && obs->second.sign)
        return {obs->second.sign>0?0:blocked,{}};
    if(!expanded.contains(key)){
        if(obs==evidence.end() && depth>0)return {blocked,{}}; // filtered or missing
        double cost=obs==evidence.end()?1:obs->second.price;
        return {cost,{{key,1.0,id(state.board)}}};
    }
    vector<Estimate> choices;
    auto moves=state.moves();
    if(moves.empty())return {state.board.side[state.board.turn^1]?0:blocked,{}};
    for(auto m:moves){
        State other=state.after(m);
        auto replies=other.moves();
        if(replies.empty()){
            if(!other.board.side[other.board.turn^1])return {};
            continue;
        }
        Estimate route;
        string branch=key+uci(m);
        for(auto r:replies){
            Estimate child=score(other.after(r),branch+uci(r),depth+1);
            route.cost+=child.cost;
            if(route.cost>=blocked)break;
            for(auto &job:child.requests)route.requests.push_back(move(job));
        }
        if(route.cost==0)return {};
        if(route.cost<blocked)choices.push_back(move(route));
    }
    if(choices.empty())return {blocked,{}};
    stable_sort(choices.begin(),choices.end(),[](auto& a,auto& b){return a.cost<b.cost;});
    Estimate best{choices.front().cost,{}};
    for(size_t i=0;i<choices.size() && i<4;++i){
        auto& c=choices[i];
        double factor=best.cost/c.cost/(1+i);
        // Favor moves with few open siblings. Give each alternative some
        // work, even while the first choice remains relatively cheap.
        for(auto& job:c.requests){
            job.weight*=factor;
            best.requests.push_back(move(job));
        }
    }
    return best;
}
}
int main(int argc,char**argv) try {
    if(argc!=5)throw runtime_error("usage: choose ROOT EXPANDED SCORES WIDTH");
    string root=argv[1],k,line;
    ifstream a(argv[2]),b(argv[3]);
    size_t len=0;
    int width=stoi(argv[4],&len);
    require(len==string_view(argv[4]).size());
    require(a && b && width>0 && width<=128);
    while(a>>k)require(k.starts_with(root) && expanded.insert(k).second);
    require(a.eof() && !a.bad());
    while(getline(b,line)){
        istringstream row(line);
        double pn,dn,work;
        int sign;
        require(bool(row>>k>>pn>>dn>>work>>sign) && k.starts_with(root));
        require(pn>=0 && dn>=0 && sign>=-1 && sign<=1);
        double cost=clamp(pow((pn+1)/(dn+1),0.26),0.1,10.);
        require(evidence.emplace(k,Observation{cost,sign}).second);
    }
    require(b.eof()&&!b.bad());
    Audit audit{{},{}};
    Estimate estimate=score(audit.start(root),root,0);
    auto& jobs=estimate.requests;
    map<string,double> weight;
    for(auto& j:jobs)weight[j.board]+=j.weight;
    auto merit=[&](const Job& j){return weight.at(j.board)/evidence.at(j.history).price;};
    for(auto& j:jobs)evidence.try_emplace(j.history);
    sort(jobs.begin(),jobs.end(),[&](const Job& x,const Job& y){
        double a=merit(x),b=merit(y);
        return a!=b?a>b:x.history<y.history;
    });
    set<string> issued;
    for(const auto& job:jobs)if(issued.insert(job.board).second){
        cout<<job.history<<'\n';
        if(--width==0)break;
    }
    cerr<<total<<'\t'<<jobs.size()<<'\t'<<weight.size()<<'\t'<<estimate.cost<<'\n';
    require(bool(cout.flush()));
    return 0;
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
