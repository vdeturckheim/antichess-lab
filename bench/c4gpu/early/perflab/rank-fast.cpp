// Optional drop-in selector for Linux. All input files must remain immutable
// during one invocation. Ranking ties and retry policy follow ../rank.cpp.
#define main reference_main
#include "../rank.cpp"
#undef main
#include <bit>
#include <cstring>
#include <cstdint>
#include <utility>
static_assert(sizeof(size_t)==8);
#include <sys/mman.h>
#include <sys/stat.h>
#include <fcntl.h>
#include <unistd.h>

// Parallel CRC streams spread probes on ARM. Collisions never identify a state.
#if defined(__aarch64__) && defined(__ARM_FEATURE_CRC32)
#include <arm_acle.h>
static inline uint64_t block(const char* x){
    uint64_t value;
    memcpy(&value,x,sizeof value);
    return value;
}
static inline size_t hashText(View s){
    const char* p=s.data();
    size_t n=s.size();
    if(n<16)return hash<View>{}(s);
    uint32_t a=n,b=~uint32_t(n);
    while(n>16){
        a=__crc32cd(a,block(p));
        b=__crc32cd(b,block(p+8));
        p+=16;
        n-=16;
    }
    a=__crc32cd(a,block(p+n-16));
    b=__crc32cd(b,block(p+n-8));
    uint64_t k=(uint64_t(a)<<32)|b;
    k^=k>>31;
    k*=0x9e3779b97f4a7c15ull;
    return k^(k>>29);
}
#else
static inline size_t hashText(View s){return hash<View>{}(s);}
#endif

class Mapping {
    View bytes;
public:
    explicit Mapping(const char *name) {
        int fd=open(name,O_RDONLY | O_CLOEXEC);
        if(fd<0) throw runtime_error(name);
        struct stat st{};
        if(fstat(fd,&st)||!S_ISREG(st.st_mode)||st.st_size<0){
            close(fd);
            throw runtime_error("input must be a regular file");
        }
        if(st.st_size){
            auto data=mmap(nullptr,st.st_size,PROT_READ,MAP_PRIVATE,fd,0);
            if(data==MAP_FAILED){
                close(fd);
                throw runtime_error("mapping input");
            }
            bytes=View(static_cast<const char*>(data),st.st_size);
        }
        close(fd);
    }
    Mapping(const Mapping&)=delete;
    Mapping& operator=(const Mapping&)=delete;
    operator View() const {return bytes;}
    ~Mapping(){if(!bytes.empty())munmap(const_cast<char*>(bytes.data()),bytes.size());}
};

// The fingerprint rejects most misses without following a pointer. Every
// fingerprint match must still pass full byte equality, including all clocks.
// One bit per hash bucket lets millions of unestimated children bypass
// the large table. Rehashing leaves the bit filter size and contents intact.
class Estimates {
    struct Slot {
        uint32_t fingerprint=0;
        uint32_t length=0;
        const char* data=nullptr;
        Estimate value{};
    };
    vector<Slot> slots;
    vector<uint64_t> filter;
    bool present(size_t h)const{
        return filter[(h>>6)&(filter.size()-1)]&(1ull<<(h&63));
    }
    size_t count=0;
    static uint32_t tag(size_t h){return uint32_t(h>>32);}
    Slot& locate(View key,size_t hash){
        size_t i=hash&(slots.size()-1);
        for(;;){
            auto& s=slots[i];
            if(!s.data || (s.fingerprint==tag(hash) && s.length==key.size()
                            && !memcmp(s.data,key.data(),s.length)))return s;
            i=(i+1)&(slots.size()-1);
        }
    }
    void grow(){
        Estimates copy(slots.size()*2);
        for(auto& s:slots)if(s.data)
            copy.locate(View(s.data,s.length),hashText(View(s.data,s.length)))=s;
        slots.swap(copy.slots);
    }
public:
    explicit Estimates(size_t expected):slots(bit_ceil(max(expected,size_t(16)))),filter(max<size_t>(1,slots.size()/4)){}
    size_t prefetch(View key)const{
        auto h=hashText(key);
        if(present(h))__builtin_prefetch(&slots[h&(slots.size()-1)],0,1);
        return h;
    }
    size_t incoming(View key)const{
        auto h=hashText(key);
        __builtin_prefetch(&slots[h&(slots.size()-1)],1,2);
        return h;
    }
    Estimate* find(View key,size_t h){
        if(!present(h))return nullptr;
        auto& s=locate(key,h);
        return s.data?&s.value:nullptr;
    }
    Estimate& insert(View key,size_t h){
        if(key.size()>UINT32_MAX)throw runtime_error("oversize key");
        if(count*10>=slots.size()*7)grow();
        auto& s=locate(key,h);
        if(s.data)return s.value;
        filter[(h>>6)&(filter.size()-1)]|=1ull<<(h&63);
        s.data=key.data();
        s.length=key.size();
        s.fingerprint=tag(h);
        ++count;
        return s.value;
    }
};
// Source rows are LF-terminated. Store the byte offset of each first FEN,
// leaving 24 bits for rejecting probes. On a hit check both text and LF.
class Positions {
    View source;
    vector<uint64_t> index;  // Byte zero cannot start a FEN: a tab always precedes it.
    size_t count=0;
    static constexpr uint64_t mask=(uint64_t(1)<<40)-1;
    void grow(){
        auto old=move(index);
        index.assign(2*old.size(),0);
        count=0;
        for(auto entry:old)if(entry){
            auto p=source.substr(entry&mask);
            auto fen=field(p,'\n');
            insert(fen,hashText(fen));
        }
    }
public:
    explicit Positions(View rows):source(rows),index(bit_ceil(max<size_t>(16,rows.size()/80))){
        if(rows.size()>mask)throw runtime_error("oversize source");
    }
    size_t prefetch(View fen)const{
        auto h=hashText(fen);
        __builtin_prefetch(&index[h&(index.size()-1)],0,1);
        return h;
    }
    bool insert(View fen,size_t h){
        if(count*10>=index.size()*7)grow();
        auto tag=h&~mask;
        auto slot=h&(index.size()-1);
        while(auto entry=index[slot]){
            size_t offset=entry&mask;
            if((entry&~mask)==tag && fen.size()<source.size()-offset &&
               source[offset+fen.size()]=='\n' &&
               !memcmp(fen.data(),source.data()+offset,fen.size()))return false;
            slot=(slot+1)&(index.size()-1);
        }
        index[slot]=tag|size_t(fen.data()-source.data());
        ++count;
        return true;
    }
};
#include "cascade.hpp"
int main(int argc,char**argv)try{
    if(argc!=7 && argc!=9 && argc!=10)throw runtime_error("rank WIDTH TURN LIMIT estimates source jitter [waves spare-tried [balanced|parent|white]]");

    auto width=num(argv[1]),turn=num(argv[2]),limit=num(argv[3]);
    if(!limit||!width)return 2;
    View policy=argc==10?argv[9]:"balanced";
    if(policy!="balanced" && policy!="parent" && policy!="white")return 2;
    Cascade cascade;
    if(auto path=getenv("CASCADE_STATUS"))cascade.load(path);
    auto tried=argc>=9?previous(argv[7],turn):unordered_set<string>{};
    unordered_set<string> spare;
    if(argc>=9){
        ifstream log(argv[8]);
        string path;
        while(getline(log,path))spare.insert(path);
        if(!log.eof())throw runtime_error("spare history");
    }
    unordered_set<View> attempted,held;
    attempted.reserve(tried.size());
    for(const auto& key: tried)attempted.insert(key);
    held.reserve(spare.size());
    for(const auto& key: spare)held.insert(key);
    Mapping est(argv[4]),src(argv[5]),randoms(argv[6]);
    View rows=est;
    Estimates stats(rows.size()/96);
    struct Score {View key;size_t hash;unsigned pn,dn;};
    Score updates[16];
    size_t sent=0,consumed=0;
    while(!rows.empty()||sent!=consumed){
        while(!rows.empty()&&sent-consumed<16){
            auto line=field(rows,'\n');
            auto key=field(line,' ');
            auto pn=num(field(line,' ')),dn=num(field(line,' '));
            field(line,' ');
            if(line=="0" && pn && dn && pn<1000000000 && dn<1000000000)
                updates[sent++%16]={key,stats.incoming(key),pn,dn};
        }
        if(consumed==sent)break;
        auto [key,h,pn,dn]=updates[consumed++%16];
        auto& e=stats.insert(key,h);
        e.sum+=log(double(pn)/dn);
        ++e.visits;
        if(!tried.empty()){
            e.loss=dn<pn;
            e.cost=log1p(min(pn,dn));
        }
    }
    Positions seen(src);
    unordered_map<View,vector<Pick>> groups;
    unordered_map<View,vector<pair<double,View>>> pool;
    rows=src;
    View jitter=randoms;
    View lastStem;
    vector<Pick>* current=nullptr;
    // Keep independent table probes in flight. Consume records in original
    // order so each unique FEN draws precisely its original jitter sample.
    struct Record {View line,key,fen;size_t fenHash,keyHash;};
    constexpr size_t ring=16;
    Record pending[ring];
    size_t start=0,posted=0;
    while(start!=posted || !rows.empty()){
        while(posted-start!=ring&&!rows.empty()){
            auto line=field(rows,'\n'),fen=line;
            auto key=field(fen,'\t');
            pending[posted++%ring]={line,key,fen,seen.prefetch(fen),stats.prefetch(key)};
        }
        auto [line,key,fen,fenHash,keyHash]=pending[start++%ring];
        if(!seen.insert(fen,fenHash))continue;
        auto stem=key.substr(0,width);
        auto it=stats.find(key,keyHash);
        Estimate e=it?*it:Estimate{};
        double score=e.visits?e.sum/e.visits:0;
        if(e.visits && fen.find(" b ")!=View::npos)score=-score;
        auto sample=field(jitter,'\n');
        double u;
        auto r=from_chars(sample.data(),sample.data()+sample.size(),u);
        if(r.ec!=errc{}||r.ptr!=sample.end()||!(u>=0 && u<1))throw runtime_error("jitter");
        double bonus=cascade.bonus(key,fen.find(" b ")!=View::npos,score);
        double w=-bonus+(key.size()-stem.size())*0.40+e.visits*0.55+2*u;
        if(turn%3==0)w-=score*0.65;
        if(turn%3==1)w+=score*0.65;
        if(turn%3==2)w-=sqrt(score*score)*0.65;
        if(!tried.empty() && e.visits && !attempted.contains(key) &&
           !held.contains(key)){
            double penalty=e.loss?0.0:(policy=="balanced"?0.6:2.0);
            if(policy=="white" && !(e.loss && fen.find(" b ")!=View::npos))penalty+=1.4;
            pool[stem].emplace_back(e.cost+penalty-bonus+0.025*key.size()+0.4*e.visits,line);
        }
        if(!current||lastStem!=stem){lastStem=stem;current=&groups[stem];}
        auto& heap=*current;
        // Avoid formatting candidates clearly above the six-digit cutoff.
        if(heap.size()==limit && w>=0.001 && w<1e5 && w>heap.front().weight+0.1)continue;
        char buf[48];
        auto end=to_chars(buf,buf+sizeof buf,w,chars_format::general,6);
        if(end.ec!=errc{})throw runtime_error("weight");
        double numeric;
        // sort -n reads only the mantissa of scientific notation.
        if(from_chars(buf,end.ptr,numeric,chars_format::fixed).ec!=errc{})return 2;
        Pick p{numeric,string(buf,end.ptr),stem,line};
        if(heap.size()==limit){
            if(!(p<heap.front()))continue;
            pop_heap(heap.begin(),heap.end());
            heap.pop_back();
        }
        heap.push_back(move(p));
        push_heap(heap.begin(),heap.end());
    }
    vector<pair<size_t,Pick>> result;
    for(auto& [key,v]:groups){
        sort_heap(v.begin(),v.end());
        for(size_t i=0;i<v.size();++i)result.emplace_back(i,move(v[i]));
    }
    auto n=min<size_t>(limit,result.size());
    partial_sort(result.begin(),result.begin()+n,result.end());
    // Preserve all fresh picks and their order. Only substitute within a stem.
    if(!tried.empty()){
        unordered_set<View> selected;
        for(size_t i=0;i<n;++i)selected.insert(result[i].second.row);
        unordered_set<View> sorted;
        for(size_t i=0;i<n;++i){
            auto& pick=result[i].second;
            auto key=pick.row.substr(0,pick.row.find('\t'));
            if(!attempted.contains(key))continue;
            auto& candidates=pool[pick.stem];
            if(sorted.insert(pick.stem).second)
                make_heap(candidates.begin(),candidates.end(),greater<>{});
            while(!candidates.empty()){
                pop_heap(candidates.begin(),candidates.end(),greater<>{});
                auto row=candidates.back().second;
                candidates.pop_back();
                if(!selected.contains(row)){
                    pick.row=row;
                    break;
                }
            }
        }
    }
    for(size_t i=0;i<n;++i)cout<<result[i].second.row<<'\n';
    return cout.flush()?0:2;
}catch(const exception& e){cerr<<"rank: "<<e.what()<<'\n';return 2;}
