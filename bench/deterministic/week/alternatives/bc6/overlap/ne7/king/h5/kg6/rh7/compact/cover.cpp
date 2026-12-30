// Joint reduction of the two heaviest Black branches. The graph only
// suggests White moves. Replay each complete list independently afterwards.
#include <map>
#include <random>
#include <unordered_map>
#define main trace_candidates
#include "../../rook29/follow.cpp"
#undef main
namespace {
using Id=array<Bits,9>;
Id id(const Board& b){return {b.side[0],b.side[1],b.pieces[1],b.pieces[2],b.pieces[3],b.pieces[4],b.pieces[5],b.pieces[6],Bits(b.turn)};}
string material(const Board& b){
    string t;
    for(int j=0;j<=1;j++){
        if(j)t+='v';
        for(int i=6;i>0;i--)t.append(popcount(b.side[j]&b.pieces[i]),"?PNBRQK"[i]);
    }
    return t;
}
map<Id,int> order;

unordered_set<int> discount;
int number(const Board& b){
   require(popcount(b.side[0]|b.side[1])==6&&b.ep<0);
   return order.try_emplace(id(b),order.size()).first->second;
}
// Report exact board, side and EP identities instead of counting path strings.
void inventory(){
    using Groups=map<string,map<string,set<Id>>>;
    Groups groups;
    map<string,size_t> totals;
    for(string s;cin>>s;){
        auto b=Audit{{},{}}.start(s).board;
        number(b);
        for(auto branch:{s.substr(238,4),string("all")}){
            ++totals[branch];
            groups[branch][material(b)].insert(id(b));
            groups[branch]["total"].insert(id(b));
        }
    }
    require(cin.eof());
    cout<<"branch\tpaths\tunique\tKNNPvKP\tKNNPvPP\tKNPvKPP\tNNPvKPP\n";
    for(auto& [branch,m]:groups){
        cout<<branch<<'\t'<<totals[branch];
        for(auto tag:{"total","KNNPvKP","KNNPvPP","KNPvKPP","NNPvKPP"})cout<<'\t'<<m[tag].size();
        cout<<'\n';
    }
}
bool shortPlan;

struct Node{
    bool white=false;
    int degree=0;
    vector<int> parent;
    vector<pair<Move,int>> moves;
};
vector<Node> g(1);
vector<pair<int,Board>> expansion;
unordered_map<uint64_t,int> idx;
vector<int> leaf;
vector<string> name;
int delta=0;
// Retain small-rank successors. The wider search also tries equally
// ranked choices and later adds links to existing vertices.
int build(const Board& b,int d=0){
   int v=rankbefore(b);
   if(v<1||v>99)return 0;
   if(popcount(b.side[0]|b.side[1])==6){
      int x=number(b);
      if(x>=int(leaf.size())){leaf.resize(1+x);name.resize(1+x);}
      if(leaf[x])return leaf[x];
      int pos=g.size();
      leaf[x]=pos;name[x]=material(b);
      g.emplace_back();
      return pos;
   }
   auto [it,f]=idx.try_emplace(ident(b),g.size());
   if(!f)return it->second;
   require(idx.size()<750000);
   int p=g.size();
   g.emplace_back();
   g[p].white=!b.turn;
   if(!b.turn&&d)expansion.emplace_back(p,b);
   MoveBuffer<MaxMoves> ms;
   expand(b,tables,ms);
   require(ms.count);
   for(int i=0;i<ms.count;i++){
       auto m=ms.moves[i];auto q=b.after(m);
       if(!shortPlan&&!d&&uci(m)!="c7d7"&&uci(m)!="e3e4")continue;
       if((shortPlan||d)&&!b.turn&&!(b.pieces[Pawn]&bit(m.from))&&popcount(q.side[0]|q.side[1])==7&&rankbefore(q)>=v+(d<delta?1:0))continue;
       int t=build(q,d+1);
       if(t)g[t].parent.push_back(p);
       if(t||b.turn){++g[p].degree;g[p].moves.push_back({m,t});}
   }
   return p;
}
void augment(){
    size_t added=0;
    for(auto& [p,b]:expansion){
        MoveBuffer<MaxMoves> ms;expand(b,tables,ms);
        for(int j=0;j<ms.count;j++){
            auto m=ms.moves[j];auto q=b.after(m);
            if(popcount(q.side[1]|q.side[0])!=7||!idx.contains(ident(q)))continue;
            int t=idx.at(ident(q));
            if(any_of(g[p].moves.begin(),g[p].moves.end(),[&](auto& v){return v.second==t;}))continue;
            ++g[p].degree;g[p].moves.push_back({m,t});g[t].parent.push_back(p);added++;
        }
    }
    cerr<<"added="<<added<<'\n';
}
using Selection=vector<uint8_t>;
struct Solver{
    vector<int> win,degree,queue;
    vector<pair<string,int>> starts;
    // A White vertex enters the attractor with its first winning child.
    // A Black vertex enters only after every legal child. A rejected child
    // still contributes to degree, so a cycle cannot justify itself.
    bool works(const Selection& marked){
        int n=g.size();win.assign(n,0);degree.resize(n);
        for(int j=1;j<n;j++)degree[j]=g[j].degree;
        queue.clear();
        for(int i=0;i<int(leaf.size());i++){
            if(leaf[i]&&marked[i]){win[leaf[i]]=-1;queue.push_back(leaf[i]);}
        }
        for(size_t i=0;i<queue.size();i++){
            int p=queue[i];
            for(int j:g[p].parent){
                if(!win[j]&&(g[j].white||!--degree[j])){
                    win[j]=p;queue.push_back(j);
                }
            }
        }
        for(auto& [key,p]:starts)if(!win[p])return false;
        return true;
    }
    Selection active;
    void mark(int p){
        if(active[p])return;
        active[p]=1;
        for(auto& [m,q]:g[p].moves){
            if(g[p].white&&q!=win[p])continue;
            mark(q);if(g[p].white)break;
        }
    }
    void update(){
        active.assign(g.size(),0);
        for(auto& [s,p]:starts)mark(p);
    }
    int count=0;
    void emit(const string& key,int p){
        require(p&&win[p]);
        require(++count<1500000);
        if(win[p]==-1){cout<<key<<'\n';return;}
        for(auto& [m,q]:g[p].moves){
            if(g[p].white&&q!=win[p])continue;
            emit(key+uci(m),q);
            if(g[p].white)break;
        }
    }
} solver;
int multiplier=35;
long evaluation(const Selection& mark){
    long c=0;
    for(int i=0;i<int(mark.size());i++)if(mark[i]&&!discount.contains(i))c+=100+(name[i]=="KNNPvKP"?multiplier:0);
    return c;
}
void loadFile(const char* f,bool old){
   ifstream in(f);require(bool(in));string s;
   while(in>>s){
      auto b=Audit{{},{}}.start(s).board;
      int i=number(b);
      if(old)discount.insert(i);
   }
}
}
int main(int argc,char** argv)try{
    if(argc==2&&string(argv[1])=="count"){inventory();return !cout;}
    require(argc==4);
    shortPlan=string(argv[1])=="short";
    require(shortPlan||string(argv[1])=="shared");
    multiplier=shortPlan?30:20;
    delta=shortPlan?0:21;
    initialize();require(load_tables());tables_read();
    loadFile(argv[2],true);
    loadFile(argv[3],false);
    int base=order.size();
    string key;while(cin>>key)solver.starts.emplace_back(key,build(Audit{{},{}}.start(key).board));
    if(!shortPlan)augment();
    leaf.resize(order.size());name.resize(order.size());
    vector<int> options;
    Selection full(order.size(),1),best(order.size());
    for(int i=0;i<int(leaf.size());i++){
        if(i<base)best[i]=1;
        if(!discount.contains(i)&&leaf[i])options.push_back(i);
    }
    cerr<<"graph="<<g.size()<<" terminals="<<leaf.size()<<" fixed="<<discount.size()<<" candidates="<<options.size()<<" old="<<base<<" oldWorks="<<solver.works(best)<<" fullWorks="<<solver.works(full)<<'\n';
    if(!solver.works(full))return 1;
    if(!solver.works(best))best=full;
    for(int i=0;i<int(leaf.size());i++)if(!leaf[i]&&!discount.contains(i))best[i]=0;
    mt19937 rng(741991);
    require(!options.empty());
    for(int t=0;t<(shortPlan?1590:1125);t++){
        auto proposed=t%3?full:best;
        shuffle(options.begin(),options.end(),rng);
        if(t%5==2)stable_sort(options.begin(),options.end(),[](int i,int j){return name[i]=="KNNPvKP"&&name[j]!="KNNPvKP";});
        if(!shortPlan&&t%3==1&&t>8){
            proposed=best;
            for(int j=0;j<1+t%14;j++)proposed[options[rng()%options.size()]]=1;
        }
        if(t%3==0&&t){
            for(int j=0;j<1+t%11;j++)proposed[options[rng()%options.size()]]=1;
        }
        require(solver.works(proposed));solver.update();
        // Drop unused exits immediately. Other removals must leave
        // the two chosen roots in the same attractor.
        for(auto i:options){
            if(!proposed[i])continue;
            proposed[i]=0;
            if(!solver.active[leaf[i]])continue;
            if(!solver.works(proposed))proposed[i]=1;
            else solver.update();
        }
        if(evaluation(proposed)<evaluation(best)){best=proposed;cerr<<"round="<<t<<" activation="<<evaluation(best)<<" unique="<<count(best.begin(),best.end(),1)<<'\n';}
    }
    require(solver.works(best));
    for(auto& [s,p]:solver.starts)solver.emit(s,p);
    cerr<<"done "<<evaluation(best)<<" secs "<<secs()<<'\n';return !cout;
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
