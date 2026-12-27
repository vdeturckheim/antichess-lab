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
#include <set>
using namespace std;
namespace fs=std::filesystem;
struct Value {
    string id, fen, file;
    int sign=0, depth=0;
    int open=-1, degree=0;
    vector<pair<string,string>> edges;
    size_t cost=0;
};
map<string,Value> table;
map<string,string> idToFen;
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
 loadJournal(dir);
#ifdef LIFT_MEMO
 Memo memo(out);
#endif
 size_t verified=0,joins=0;
 while(getline(cin,key,'\t')&&getline(cin,f)){
    if(!key.starts_with("x")||key.find_first_not_of("xabcdefgh12345678nbrqk")!=string::npos) throw runtime_error("bad key");
    auto [it,inserted]=idToFen.emplace(key,f);
    if(!inserted && it->second!=f) throw runtime_error("ambiguous key");
    if(!inserted) continue;
    Value &v=table[f];
    if(v.id.empty()){v.id=key; v.fen=f;}
    string file=dir+"/"+key+".json";
    if(!fs::exists(file)){if(!offsets.count(key))continue;file=archiveName+"#"+key;}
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
 for(auto& [_,v]:table){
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
    if(opp && !v.sign)for(int j=0;j<moves.count;j++){
        auto m=moves.items[j];
        int q=kind(p.squares[m.from])==Pawn||p.squares[m.to]?0:quiet+1;
        v.edges.emplace_back(Replay::uci(m),fen(play(p,m),q,num+p.side));
    }
    order.push_back(&v);
 }
 sort(order.begin(),order.end(),[](auto a,auto b){return a->depth>b->depth;});
 for(auto ptr:order){
    auto& v=*ptr;if(v.sign)continue;
    Value* candidate=nullptr;string move;
    v.open=0;
    for(auto& [m,child]:v.edges){
       auto it=table.find(child);
       if(it==table.end()||!it->second.sign){++v.open;continue;}
       if(it->second.sign==-1&&(!candidate||it->second.cost<candidate->cost)){
           candidate=&it->second;move=m;
       }
    }
    if(v.edges.empty()||(!candidate&&v.open)) continue;
    string s=string("{\"outcome\":\"")+(candidate?"win":"loss")+"\",\"children\":[";
    size_t expected=0;
    for(auto& [m,child]:v.edges){
       if(candidate && move!=m)continue;
       auto& t=table.at(child);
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
 for(auto& [id,fen]:idToFen){
    auto& v=table.at(fen);
    records<<id<<'\t'<<v.sign<<'\t'<<v.open<<'\t'<<v.degree<<'\t'<<v.cost<<'\t'<<v.file<<'\t'<<fen<<'\n';
 }
 set<string> seen;
 auto visit=[&](auto&& self,const string& id,const string& f)->void{
    auto& v=table.at(f);
    if(v.sign || !seen.insert(f).second)return;
    todo<<id<<'\t'<<f<<'\n';
    for(auto& [m,child]:v.edges) {
       if(table.count(child))self(self,id+m,child);
       else newchild<<id+m<<'\t'<<child<<'\n';
    }
 };
 ifstream seeds(argv[3]);
 if(!seeds)throw runtime_error("seed file missing");
 while(getline(seeds,key,'\t')&&getline(seeds,f))visit(visit,key,f);
#ifdef LIFT_MEMO
 memo.finish();
#endif
 cerr<<"verified "<<verified<<" joins "<<joins<<" paths "<<idToFen.size()<<" FENs "<<table.size()<<" active "<<seen.size()<<'\n';
}
