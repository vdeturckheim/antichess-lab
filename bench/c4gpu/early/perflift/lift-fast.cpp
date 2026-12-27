// Read tab-separated UCI paths and FENs. Proof numbers guide scheduling only.
// New direct and joined proofs pass the unchanged JSON checker.
#define main old_replay_main
#include "tests/replay.cpp"
#undef main
#include <array>
#include <bit>
#include <charconv>
#include <concepts>
#include <cstring>
#include <deque>
#include <filesystem>
#include <map>
#include <unordered_map>
#include <unordered_set>
#include <exception>
using namespace std;
namespace fs=std::filesystem;
// Avoid per-field stream sentries and numeric locale lookups on the TSV path.
class Tsv {
    std::ofstream out;
    std::string bytes;
    static constexpr size_t chunk=1<<18;
    void drain(){
        out.write(bytes.data(),bytes.size());
        bytes.clear();
    }
public:
    explicit Tsv(const std::string& path):out(path){
        out.exceptions(std::ios::failbit|std::ios::badbit);
        bytes.reserve(chunk+1024);
    }
    Tsv& operator<<(std::string_view text){
        bytes.append(text);
        if(bytes.size()>=chunk)drain();
        return *this;
    }
    Tsv& operator<<(char ch){bytes.push_back(ch);return *this;}
    template<std::integral T> Tsv& operator<<(T value){
        char tmp[32];
        auto [end,error]=std::to_chars(tmp,tmp+sizeof tmp,value);
        if(error!=std::errc{})throw std::runtime_error("TSV integer");
        return *this<<std::string_view(tmp,end-tmp);
    }
    void finish(){drain(); out.close();}
};
struct Value;
struct Edge { Move move; uint8_t length; Value* target; };
struct Value {
    string id, fen, file;
    int sign=0, depth=0;
    int open=-1, degree=0;
    bool visited=false;
    vector<Edge> edges;
    vector<char> missing;
    size_t cost=0;
};
// Child FENs are exactly those of bench/frontier/expand.cpp. Copy unchanged
// ranks from a canonical parent board, never from untrusted input text.
// En passant removes the captured pawn from the moving pawn's original rank.
struct BoardText {
    char digits[72];
    unsigned start[9];
    static char* rankText(char* out,const Position& p,int y){
        int empty=0;
        for(int x=0;x<8;++x){
            auto piece=p.squares[8*y+x];
            if(!piece){++empty;continue;}
            if(empty)*out++=char('0'+empty);
            empty=0;
            *out++=" PNBRQK  pnbrqk"[piece];
        }
        if(empty)*out++=char('0'+empty);
        if(y)*out++='/';
        return out;
    }
    explicit BoardText(const Position& parent){
        auto out=digits;
        for(int i=0;i<8;++i){
            start[i]=out-digits;
            out=rankText(out,parent,7-i);
        }
        start[8]=out-digits;
    }
    // At most 71 board chars, 9 separators and flags, two signed int fields.
    static constexpr size_t capacity=128;
    string_view child(char (&text)[capacity],const Position& p,Move m,int q,int num)const{
        char* out=text;
        auto copy=[&](int a,int b){
            auto n=start[b]-start[a];
            memcpy(out,digits+start[a],n);
            out+=n;
        };
        int a=7-m.from/8,b=7-m.to/8;
        if(a>b)swap(a,b);
        copy(0,a);
        out=rankText(out,p,7-a);
        if(b!=a){
            copy(a+1,b);
            out=rankText(out,p,7-b);
        }
        copy(b+1,8);
        memcpy(out,p.side?" b - ":" w - ",5);out+=5;
        if(p.ep<0)*out++='-';
        else{*out++=char('a'+p.ep%8);*out++=char('1'+p.ep/8);}
        *out++=' ';
        auto clock=to_chars(out,text+capacity,q);
        if(clock.ec!=errc{}||clock.ptr>=text+capacity)throw runtime_error("FEN clock");
        out=clock.ptr;
        *out++=' ';
        auto full=to_chars(out,text+capacity,num);
        if(full.ec!=errc{})throw runtime_error("FEN number");
        out=full.ptr;
        return {text,size_t(out-text)};
    }
};
// A slot points into rows by index. Text is owned by stable vertices and
// aliases. Hashes only select probes. Match the complete key, including
// en passant and both counters in a FEN. No mutations during expansion.
class Index {
    struct Slot {uint32_t tag=0,id=0;};
    vector<Slot> slots;
    vector<pair<string_view,Value*>> rows;
    void place(size_t n){
        size_t h=hash<string_view>{}(rows[n].first);
        size_t i=h&(slots.size()-1);
        while(slots[i].id)i=(i+1)&(slots.size()-1);
        slots[i]={uint32_t(h>>32),uint32_t(n+1)};
    }
public:
    size_t size()const{return rows.size();}
    void reserve(size_t n){
        rows.reserve(n);
        slots.resize(bit_ceil(max<size_t>(16,n*2)));
    }
    size_t prefetch(string_view key)const{
        auto h=hash<string_view>{}(key);
        __builtin_prefetch(&slots[h&(slots.size()-1)],0,1);
        return h;
    }
    Value* lookup(string_view key)const{
        return lookup(key,hash<string_view>{}(key));
    }
    Value* lookup(string_view key,size_t h)const{
        size_t i=h&(slots.size()-1);
        while(auto id=slots[i].id){
            if(slots[i].tag==uint32_t(h>>32)&&rows[id-1].first==key)
                return rows[id-1].second;
            i=(i+1)&(slots.size()-1);
        }
        return nullptr;
    }
    void append(string_view key,Value* target){
        if(size()>=UINT32_MAX)throw runtime_error("frontier capacity");
        if(size()*2>=slots.size()){
            slots.assign(slots.size()*2,{});
            for(size_t i=0;i<size();++i)place(i);
        }
        rows.emplace_back(key,target);
        place(size()-1);
    }
    auto sorted()&&{
        slots.clear();
        sort(rows.begin(),rows.end(),[](auto a,auto b){return a.first<b.first;});
        return move(rows);
    }
};
deque<Value> vertices;
deque<string> aliases;
Index table,idToFen;
bool validKey(string_view key){
    static constexpr auto valid=[]{
        array<bool,256> values{};
        for(auto c:string_view("xabcdefgh12345678nbrqk"))values[uint8_t(c)]=true;
        return values;
    }();
    if(!key.starts_with('x'))return false;
    for(unsigned char c:key)if(!valid[c])return false;
    return true;
}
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
// Parse canonical clocks with no stream allocations. Fall back to the
// original parser for extra fields, unusual whitespace or signed values.
static pair<int,int> counters(const string& fen){
    int q,n;
    string_view fields=fen;
    auto split=fields.rfind(' ');
    if(split!=fields.npos && split>0 && count(fields.begin(),fields.end(),' ')==5 &&
       fields.find_first_of("\t\r\n\f\v")==fields.npos){
        auto prev=fields.rfind(' ',split-1);
        auto p=fields.data();
        auto a=from_chars(p+prev+1,p+split,q);
        auto b=from_chars(p+split+1,p+fields.size(),n);
        if(a.ec==errc{}&&b.ec==errc{}&&a.ptr==p+split&&b.ptr==p+fields.size())
            return {q,n};
    }
    istringstream row(fen);
    string part;
    if(!(row>>part>>part>>part>>part>>q>>n))throw runtime_error("bad fen");
    return {q,n};
}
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
 idToFen.reserve(offsets.size()*2+1024);
#ifdef LIFT_MEMO
 Memo memo(out);
#endif
 size_t verified=0,joins=0;
 while(getline(cin,key,'\t')&&getline(cin,f)){
    if(!validKey(key))throw runtime_error("bad key");
    if(auto previous=idToFen.lookup(key)){
        if(previous->fen!=f)throw runtime_error("ambiguous key");
        continue;
    }
    Value* ptr=table.lookup(f);
    string_view path;
    if(!ptr){
        ptr=&vertices.emplace_back();
        ptr->id=key;
        ptr->fen=f;
        table.append(ptr->fen,ptr);
        path=ptr->id;
    }else{
        path=aliases.emplace_back(key);
    }
    idToFen.append(path,ptr);
    Value& v=*ptr;
    string file;
    if(loose.contains(key))file=dir+"/"+key+".json";
    else{if(!offsets.count(key))continue;file=archiveName+"#"+key;}
    int sign;try{
#ifdef LIFT_MEMO
        sign=memo.check(key,v,readJson(file));
#else
        sign=replay(v,readJson(file));
#endif
    }catch(const exception& e){cerr<<key<<" "<<e.what()<<" "<<v.fen<<endl;return 2;}
    if(v.sign && v.sign!=sign) throw runtime_error("outcome conflict");
    saveJson(key,file);
    v.file=move(file);v.sign=sign;++verified;
 }
 vector<Value*> order;
 order.reserve(vertices.size());
 for(auto& v:vertices)order.push_back(&v);
 // All positions are now registered. Expansion writes only its own vertex.
 exception_ptr failure;
 auto expand=[&](Value& v){
    auto [quiet,num]=counters(v.fen);
    auto p=parse(v.fen);v.depth=2*num+p.side;
    auto moves=legal(p);
    bool opp=false;
    for(auto pc:p.squares) if(pc&&color(pc)!=p.side)opp=true;
    v.degree=opp?moves.count:0;
    // Already solved nodes cannot be revisited by the frontier walk.
    if(!opp||v.sign)return;
    v.edges.reserve(moves.count);
    BoardText board(p);
    v.missing.reserve(moves.count*BoardText::capacity);
    struct Probe {char buf[BoardText::capacity];string_view fen;size_t hash;};
    constexpr int window=16;
    Probe buf[window];
    for(int base=0;base<moves.count;base+=window){
        int count=min(window,moves.count-base);
        for(int k=0;k<count;++k){
            auto m=moves.items[base+k];
            int q=kind(p.squares[m.from])==Pawn||p.squares[m.to]?0:quiet+1;
            auto& probe=buf[k];
            probe.fen=board.child(probe.buf,play(p,m),m,q,num+p.side);
            probe.hash=table.prefetch(probe.fen);
        }
        for(int k=0;k<count;++k){
            auto child=buf[k].fen;
            auto target=table.lookup(child,buf[k].hash);
            if(!target)v.missing.insert(v.missing.end(),child.begin(),child.end());
            v.edges.push_back({moves.items[base+k],uint8_t(child.size()),target});
        }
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
    const Edge* candidate=nullptr;
    v.open=0;
    for(auto& e:v.edges){
       auto t=e.target;
       if(!t||!t->sign){++v.open;continue;}
       if(t->sign==-1&&(!candidate||t->cost<candidate->target->cost))candidate=&e;
    }
    if(v.edges.empty()||(!candidate&&v.open)) continue;
    string s=string("{\"outcome\":\"")+(candidate?"win":"loss")+"\",\"children\":[";
    size_t expected=0;
    for(auto& e:v.edges){
       if(candidate && candidate!=&e)continue;
       auto& t=*e.target;
       expected+=t.cost;
       if(expected>1500000)break;
       if(s.back()!= '[')s+=',';
       s+="{\"move\":\""+Replay::uci(e.move)+"\",\"proof\":"+readJson(t.file)+"}";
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
 Tsv records(out+"/status.tsv"),todo(out+"/todo.tsv"),newchild(out+"/children.tsv");
 auto paths=move(idToFen).sorted();
 for(auto& [id,ptr]:paths){
    auto& v=*ptr;
    records<<id<<'\t'<<v.sign<<'\t'<<v.open<<'\t'<<v.degree<<'\t'<<v.cost<<'\t'<<v.file<<'\t'<<v.fen<<'\n';
 }
 size_t seen=0;
 auto visit=[&](auto&& self,string& id,Value& v)->void{
    if(v.sign || v.visited)return;
    v.visited=true;++seen;
    todo<<id<<'\t'<<v.fen<<'\n';
    size_t offset=0;
    for(auto& [m,length,target]:v.edges) {
       if(target){
          if(target->sign||target->visited)continue;
          auto n=id.size();
          id+=Replay::uci(m);
          self(self,id,*target);
          id.resize(n);
       }else{
          newchild<<id<<Replay::uci(m)<<'\t'<<string_view(v.missing.data()+offset,length)<<'\n';
          offset+=length;
       }
    }
 };
 ifstream seeds(argv[3]);
 if(!seeds)throw runtime_error("seed file missing");
 while(getline(seeds,key,'\t')&&getline(seeds,f)){
    auto start=table.lookup(f);
    if(!start)throw runtime_error("unknown seed");
    visit(visit,key,*start);
 }
 records.finish();todo.finish();newchild.finish();
#ifdef LIFT_MEMO
 memo.finish();
#endif
 cerr<<"verified "<<verified<<" joins "<<joins<<" paths "<<paths.size()<<" FENs "<<table.size()<<" active "<<seen<<'\n';
}
