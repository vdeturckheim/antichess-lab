// Read tab-separated UCI paths and FENs. Proof numbers guide scheduling only.
// A direct or joined result always passes the standalone JSON checker.
#define main old_replay_main
#include "tests/replay.cpp"
#undef main
#define main old_expand_main
#include "bench/frontier/expand.cpp"
#undef main
#include <filesystem>
#include <map>
#include <unordered_map>
#include <unordered_set>
#include <exception>
using namespace std;
namespace fs=std::filesystem;
struct Value;
struct Edge { string move,fen; Value* target; };
struct Value {
    string id, fen, file;
    int sign=0, depth=0;
    int open=-1, degree=0;
    bool visited=false;
    vector<Edge> edges;
    size_t cost=0;
};
unordered_map<string,Value> table;
map<string,Value*> idToFen;
#include "journal.hpp"
int replay(Value& v, const string& s) {
    istringstream row(v.fen);
    string junk;
    int clock;
    if (!(row>>junk>>junk>>junk>>junk>>clock) || clock<0) throw runtime_error("bad clock");
    Replay test{s};
    bool ok=test.check(parse(v.fen),clock);
    if(!test.json.empty()) throw runtime_error("trailing JSON");
    v.cost=test.nodes;
    return ok?1:-1;
}
#ifdef LIFT_MEMO
#include "memo.hpp"
#endif
int main(int argc,char** argv) {
 if (argc!=4) throw runtime_error("lift proofs output-dir roots.tsv <all.tsv");
 string key,f,dir=argv[1],out=argv[2];
 fs::create_directories(out);
 ios::sync_with_stdio(false);
 cin.tie(nullptr);
 loadJournal(dir);
 // Single writer: the set of loose certificates can only shrink during lift.
 unordered_set<string> loose;
 for(const auto& entry:fs::directory_iterator(dir))
    if(entry.path().extension()==".json")loose.emplace(entry.path().stem().string());
 table.reserve(offsets.size()*2+1024);
#ifdef LIFT_MEMO
 Memo memo(out);
#endif
 size_t verified=0,joins=0;
 while(getline(cin,key,'\t')&&getline(cin,f)){
    if(!key.starts_with("x")||key.find_first_not_of("xabcdefgh12345678nbrqk")!=string::npos) throw runtime_error("bad key");
    auto [it,inserted]=idToFen.emplace(key,nullptr);
    if(!inserted && it->second->fen!=f) throw runtime_error("ambiguous key");
    if(!inserted) continue;
    Value &v=table[f]; it->second=&v;
    if(v.id.empty()){v.id=key; v.fen=f;}
    string file=dir+"/"+key+".json";
    if(!loose.contains(key)){if(!offsets.count(key))continue;file=archiveName+"#"+key;}
    int sign;try{
#ifdef LIFT_MEMO
        sign=memo.check(key,v,readJson(file));
#else
        sign=replay(v,readJson(file));
#endif
    }catch(const exception& e){cerr<<key<<" "<<e.what()<<" "<<v.fen<<endl;return 2;}
    if(v.sign && v.sign!=sign) throw runtime_error("outcome conflict");
    saveJson(key,file);
    v.file=file;v.sign=sign;++verified;
 }
 vector<Value*> order;
 for(auto& [_,v]:table)order.push_back(&v);
 // All positions are now registered. Expansion writes only its own vertex.
 exception_ptr failure;
 auto expand=[&](Value& v){
    string part;
    int quiet,num;
    istringstream fields(v.fen);
    if(!(fields>>part>>part>>part>>part>>quiet>>num)) throw runtime_error("bad fen");
    auto p=parse(v.fen);v.depth=2*num+p.side;
    auto moves=legal(p);
    bool opp=false;
    for(auto pc:p.squares) if(pc&&color(pc)!=p.side)opp=true;
    v.degree=opp?moves.count:0;
    // Already solved nodes cannot be revisited by the frontier walk.
    if(opp && !v.sign)v.edges.reserve(moves.count);
    if(opp && !v.sign)for(int j=0;j<moves.count;j++){
        auto m=moves.items[j];
        int q=kind(p.squares[m.from])==Pawn||p.squares[m.to]?0:quiet+1;
        auto child=fen(play(p,m),q,num+p.side);
        auto it=table.find(child);
        Value* target=it==table.end()?nullptr:&it->second;
        v.edges.push_back({Replay::uci(m),move(child),target});
    }
 };
#ifdef _OPENMP
#pragma omp parallel for schedule(dynamic,256) num_threads(4) if(order.size()>8192)
#endif
 for(size_t i=0;i<order.size();++i){
    try{expand(*order[i]);}catch(...){
#ifdef _OPENMP
#pragma omp critical
#endif
       {if(!failure)failure=current_exception();}
    }
 }
 if(failure)rethrow_exception(failure);
 sort(order.begin(),order.end(),[](auto a,auto b){return a->depth>b->depth;});
 for(auto ptr:order){
    auto& v=*ptr;if(v.sign)continue;
    Value* candidate=nullptr;string move;
    v.open=0;
    for(auto& [m,child,target]:v.edges){
       if(!target||!target->sign){++v.open;continue;}
       if(target->sign==-1&&(!candidate||target->cost<candidate->cost)){
           candidate=target;move=m;
       }
    }
    if(v.edges.empty()||(!candidate&&v.open)) continue;
    string s=string("{\"outcome\":\"")+(candidate?"win":"loss")+"\",\"children\":[";
    size_t expected=0;
    for(auto& [m,child,target]:v.edges){
       if(candidate && move!=m)continue;
       auto& t=*target;
       expected+=t.cost;
       if(expected>1500000)break;
       if(s.back()!= '[')s+=',';
       s+="{\"move\":\""+m+"\",\"proof\":"+readJson(t.file)+"}";
    }
    if(expected>1500000)continue;
    s+="]}";
    try { v.sign=replay(v,s); } catch(const exception& e){
       cerr<<"cannot lift "<<v.id<<" "<<e.what()<<'\n';continue;
    }
    v.file=out+"/"+v.id+".json";
    if(!(ofstream(v.file)<<s<<endl)) throw runtime_error("write failed");
    ++joins;
 }
 ofstream records(out+"/status.tsv"),todo(out+"/todo.tsv"),newchild(out+"/children.tsv");
 for(auto& [id,ptr]:idToFen){
    auto& v=*ptr;
    records<<id<<'\t'<<v.sign<<'\t'<<v.open<<'\t'<<v.degree<<'\t'<<v.cost<<'\t'<<v.file<<'\t'<<v.fen<<'\n';
 }
 size_t seen=0;
 auto visit=[&](auto&& self,const string& id,Value& v)->void{
    if(v.sign || v.visited)return;
    v.visited=true;++seen;
    todo<<id<<'\t'<<v.fen<<'\n';
    for(auto& [m,child,target]:v.edges) {
       if(target)self(self,id+m,*target);
       else newchild<<id<<m<<'\t'<<child<<'\n';
    }
 };
 ifstream seeds(argv[3]);
 if(!seeds)throw runtime_error("seed file missing");
 while(getline(seeds,key,'\t')&&getline(seeds,f))visit(visit,key,table.at(f));
#ifdef LIFT_MEMO
 memo.finish();
#endif
 cerr<<"verified "<<verified<<" joins "<<joins<<" paths "<<idToFen.size()<<" FENs "<<table.size()<<" active "<<seen<<'\n';
}
