// Read only compact subtree indices plus bounded point reads into their journals.
// Acceptance requires replay at the destination with its complete opening history.
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#include <sys/mman.h>
#include <sys/stat.h>
#include <fcntl.h>
#include <unistd.h>

namespace {
using namespace std;
struct Result {int sign=0;string proof;};
size_t bytes=0, probes=0, rejected=0, ep=0, composed=0;
constexpr size_t maxBytes=512ull<<20, maxProof=8ull<<20;

struct Book {
    // Compact layout from bench/cluster/cache/index.hpp
    struct Entry {uint32_t tag,len;uint64_t offset;};
    static constexpr size_t slots=1u<<24;
    int fd=-1;
    const Entry* data=nullptr;
    explicit Book(string dir){
        int idx=open((dir+"/index.bin").c_str(),O_RDONLY);
        fd=open((dir+"/certificates.tsv").c_str(),O_RDONLY);
        struct stat stat{};
        if(idx<0||fd<0||fstat(idx,&stat)||stat.st_size!=slots*sizeof(Entry))
            throw runtime_error("compact index required");
        data=(Entry*)mmap(nullptr,stat.st_size,PROT_READ,MAP_PRIVATE,idx,0);
        close(idx);
        if(data==MAP_FAILED)throw runtime_error("mapping failed");
    }
    ~Book(){close(fd);munmap((void*)data,slots*sizeof(Entry));}
    string lookup(uint64_t h)const{
        for(int i=0;i<4;i++){
            auto e=data[(h&(slots-4))+i];
            if(!e.len||e.tag!=(h>>32)||e.len>maxProof||bytes+e.len>maxBytes)continue;
            string s(e.len,' ');
            bytes+=e.len;
            if(pread(fd,s.data(),e.len,e.offset)==e.len)return s;
        }
        return {};
    }
};
struct Solver{
    Book& first;
    Book& second;
    int left=0;
    Result probe(const Position& p,int clock,int want,int alt){
        const auto base=hash<string_view>{}({reinterpret_cast<const char*>(p.squares),64});
        auto query=[&](int square)->Result{
            uint64_t h=base^(uint64_t(2*(1+square)+p.side)*0x9e3779b97f4a7c15ULL);
            ++probes;
            for(auto book:{&first,&second}){
                auto s=book->lookup(h);
                if(s.empty())continue;
                int sign=s.starts_with("{\"outcome\":\"win\"")?1:-1;
                if(want&&sign!=want)continue;
                try{
                    Replay r{s,{}};
                    if((r.check(p,clock)?1:-1)!=sign||!r.json.empty())throw runtime_error("invalid match");
                }catch(const runtime_error&){++rejected;continue;}
                ep+=p.ep!=square;
                return {sign,move(s)};
            }
            return {};
        };
        if(auto x=query(p.ep);x.sign)return x;
        if(!alt)return {};
        if(p.ep!=-1)if(auto x=query(-1);x.sign)return x;
        int start=p.side?16:40;
        for(int i=start;i<start+8;++i){
            if(i==p.ep || p.squares[i] || p.squares[i+(p.side?8:-8)]!=(Pawn|((1-p.side)<<3)))continue;
            if(auto x=query(i);x.sign)return x;
        }
        return {};
    }
    Result search(const Position& p,int clock,int d,int want=0){
        if(left--<=0||bytes>=maxBytes)return {};
        if(auto x=probe(p,clock,want,d>=-1);x.sign)return x;
        auto l=legal(p);
        bool opponent=false;
        for(auto pc:p.squares)if(pc&&color(pc)!=p.side)opponent=true;
        if(!opponent||!l.count)return opponent?
            Result{1,R"({"outcome":"win","children":[]})"}:
            Result{-1,R"({"outcome":"loss","children":[]})"};
        if(clock>=99||d<=-8||(d<=0&&l.count>1))return {};
        bool complete=want!=1;
        string loss=R"({"outcome":"loss","children":[)";
        for(int i=0;i<l.count;++i){
            auto m=l.items[i];
            int next=kind(p.squares[m.from])==Pawn||p.squares[m.to]?0:clock+1;
            auto child=search(play(p,m),next,d-1,want<0?1:complete?0:-1);
            if(child.sign<0){
                ++composed;
                return {1,"{\"outcome\":\"win\",\"children\":[{\"move\":\""+Replay::uci(m)+
                          "\",\"proof\":"+child.proof+"}]}"};
            }
            if(!child.sign||loss.size()+child.proof.size()>maxProof)complete=false;
            if(!complete&&want<0)return {};
            if(complete){
                if(i)loss+=',';
                loss+="{\"move\":\""+Replay::uci(m)+"\",\"proof\":"+child.proof+"}";
            }
        }
        if(complete)return {-1,loss+"]}"};
        return {};
    }
};
}
int main(int argc,char**argv)try{
    if(argc!=4)return 2;
    Book a(argv[1]),b(argv[2]);
    Solver solver{a,b};
    int depth=stoi(argv[3]);
    if(depth<0||depth>8)return 2;
    size_t roots=0,hits=0;
    string key;
    while(getline(cin,key)){
        ++roots;
        Replay r{{},{}};
        auto p=follow(key,r);
        solver.left=5000;
        auto answer=solver.search(p.board,p.clock,depth);
        if(!answer.sign)continue;
        r.json=answer.proof;
        try{
            if((r.check(p.board,p.clock)?1:-1)!=answer.sign||!r.json.empty())throw runtime_error("bad answer");
        }catch(const runtime_error&){++rejected;continue;}
        ++hits;
        cout<<key<<'\t'<<answer.proof<<'\n';
    }
    cerr<<"targets="<<roots<<" lookups="<<probes<<" bytes="<<bytes<<" hits="<<hits
        <<" alternate="<<ep<<" joined="<<composed<<" rejected="<<rejected<<'\n';
    return cin.eof()&&cout.flush()?0:1;
}catch(const exception& e){cerr<<e.what()<<'\n';return 2;}
