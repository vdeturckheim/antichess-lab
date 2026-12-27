// Exact replacement for spare.cpp on the worker's frozen scheduling inputs.
// Keep todo in memory. Stream the larger files once, retaining only top picks.
#include <algorithm>
#include <unistd.h>
#include <fcntl.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <bit>
#include <charconv>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <string>
#include <string_view>
#include <vector>
using namespace std;
using View = string_view;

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

struct Task {
    View key,fen;
    unsigned pn=0,dn=0;
    bool skip=false;
};

struct Index {
    struct Slot { uint32_t tag=0, id=0; };
    vector<Slot> slots;
    vector<Task> tasks;

    explicit Index(size_t rows):slots(bit_ceil(max<size_t>(16,rows*2))){
        tasks.reserve(rows);
    }
    size_t prefetch(View key)const{
        auto h=hashText(key);
        __builtin_prefetch(&slots[h&(slots.size()-1)],0,1);
        return h;
    }
    Slot& locate(View key,size_t hash){
        size_t i=hash&(slots.size()-1);
        for(;;){
            auto& slot=slots[i];
            if(!slot.id || (slot.tag==uint32_t(hash>>32) &&
                          tasks[slot.id-1].key==key))return slot;
            i=(i+1)&(slots.size()-1);
        }
    }
    void record(View key,View fen,bool replace=false){
        auto hash=hashText(key);
        auto& slot=locate(key,hash);
        if(slot.id){
            // The scheduler keeps the first task. The import filter keeps
            // the last task, matching the assignment in overlap.sh.
            if(replace)tasks[slot.id-1].fen=fen;
            return;
        }
        tasks.push_back({key,fen});
        slot={uint32_t(hash>>32),uint32_t(tasks.size())};
    }
    Task* find(View key,size_t hash){
        auto i=locate(key,hash).id;
        return i ? &tasks[i-1] : nullptr;
    }
};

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

// Queue independent lookups while preserving order. In particular, a skip
// is sticky, and the most recent admissible estimate supplies the score.
struct Reader {
    struct Row { View key,text; size_t hash; };
    Row buffer[16];
    Index& tasks;
    View input;
    const char* resident;
    char sep;
    size_t sent=0,read=0;
    Reader(Index& t,View f,char delim):tasks(t),input(f),resident(f.data()),sep(delim){}
    bool next(){
        while(sent-read<16){
            auto& r=buffer[sent%16];
            auto split=input.find(sep);
            if(split==View::npos || split+1==input.size())break;
            r.key=input.substr(0,split);
            input.remove_prefix(split+1);
            auto newline=input.find('\n');
            r.text=input.substr(0,newline);
            input.remove_prefix(newline==View::npos?input.size():newline+1);
            r.hash=tasks.prefetch(r.key);
            ++sent;
        }
        // No views retained in the heap point into the streamed files.
        // Release whole consumed regions before touching later records.
        constexpr size_t chunk=1u<<21;
        if(sent!=read && buffer[read%16].key.data()-resident>=ptrdiff_t(chunk)){
            madvise(const_cast<char*>(resident),chunk,MADV_DONTNEED);
            resident+=chunk;
        }
        return sent!=read;
    }
    Row& take(){return buffer[read++%16];}
};

template<class T> bool number(View& line,T& value,char sep){
    auto r=from_chars(line.data(),line.data()+line.size(),value);
    if(r.ec!=errc{})return false;
    line.remove_prefix(r.ptr-line.data());
    if(!sep)return true;
    if(line.empty() || line.front()!=sep)return false;
    line.remove_prefix(1);
    return true;
}

struct Pick {
    double score;
    const Task* task;
    bool operator<(const Pick& rhs)const{
        return score!=rhs.score ? score<rhs.score : task->key<rhs.task->key;
    }
};

int main(int argc,char** argv)try{
    bool onlyOpen=argc==4 && View(argv[1])=="--open";
    if(!onlyOpen && argc!=5 && argc!=6)return 2;
    unsigned limit=64;
    char extra;
    if(argc==6 && (sscanf(argv[5],"%u%c",&limit,&extra)!=1 ||
                   limit<1 || limit>576))return 2;
    Mapping sourceMap(argv[onlyOpen ? 2 : 1]);
    View todo=sourceMap;
    Mapping status(argv[onlyOpen ? 3 : 2]);
    size_t rows=count(todo.begin(),todo.end(),'\n')+1;
    if(rows>UINT32_MAX)return 2;
    Index tasks(rows);
    View source=todo;
    while(!source.empty()){
        auto split=source.find('\t');
        if(split==View::npos || split+1==source.size())break;
        View key=source.substr(0,split);
        source.remove_prefix(split+1);
        auto end=source.find('\n');
        tasks.record(key,source.substr(0,end),onlyOpen);
        if(end==View::npos)break;
        source.remove_prefix(end+1);
    }
    if(onlyOpen){
        // Exact filter on lift's seven-column TSV. These rows are candidates
        // for import only; replay must still check their certificates.
        Reader results(tasks,status,'\t');
        while(results.next()){
            auto& [k,line,h]=results.take();
            if(!line.starts_with("0\t"))continue;
            auto t=tasks.find(k,h);
            if(!t)continue;
            View cols=line;
            for(int i=0;i<5;++i){
                auto sep=cols.find('\t');
                if(sep==View::npos)return 2;
                cols.remove_prefix(sep+1);
            }
            if(cols==t->fen)cout<<k<<'\n';
        }
        return cout.flush()?0:2;
    }
    Mapping estimates(argv[3]);
    ifstream tried(argv[4]);
    if(!tried)return 2;
    string previous;
    while(getline(tried,previous))if(auto t=tasks.find(previous,hashText(previous)))t->skip=true;
    Reader scores(tasks,estimates,' ');
    while(scores.next()){
        auto& [k,line,h]=scores.take();
        auto t=tasks.find(k,h);
        if(!t || t->skip)continue;
        unsigned pn,dn,expanded;
        int outcome;
        View cols=line;
        if(!(number(cols,pn,' ') && number(cols,dn,' ') && number(cols,expanded,' ') &&
             number(cols,outcome,0)) &&
            sscanf(string(line).c_str(),"%u %u %u %d",&pn,&dn,&expanded,&outcome)!=4)return 2;
        if(outcome || !pn || !dn || expanded>180000){t->skip=true;continue;}
        // Preserve the latest valid estimate. Defer costly log scores
        // until all exclusions and the current path/FEN check pass.
        t->pn=pn;
        t->dn=dn;
    }
    vector<Pick> ranked;
    ranked.reserve(limit);
    Reader results(tasks,status,'\t');
    while(results.next()){
        auto& [k,line,h]=results.take();
        auto t=tasks.find(k,h);
        if(!t || t->skip || !t->pn)continue;
        int sign,open,degree;
        View cols=line;
        if(!(number(cols,sign,'\t') && number(cols,open,'\t') && number(cols,degree,0)) &&
            sscanf(string(line).c_str(),"%d %d %d",&sign,&open,&degree)!=3)return 2;
        if(sign || open<=0 || k.size()>216 ||
           View(line).substr(line.rfind('\t')+1)!=t->fen)continue;
        bool white=t->fen.find(" w ")!=View::npos;
        double score=log1p(min(t->pn,t->dn))+0.025*k.size()+((t->pn<t->dn)==white?0:0.45);
        Pick p{score+0.35*log1p(open),t};
        if(ranked.size()==limit){
            if(!(p<ranked.front()))continue;
            pop_heap(ranked.begin(),ranked.end());
            ranked.pop_back();
        }
        ranked.push_back(p);
        push_heap(ranked.begin(),ranked.end());
    }
    if(!tried.eof())return 2;
    sort_heap(ranked.begin(),ranked.end());
    for(auto p:ranked)cout<<p.task->key<<'\t'<<p.task->fen<<'\n';
    return cout.flush()?0:2;
}catch(const exception& e){
    cerr<<"spare: "<<e.what()<<'\n';
    return 2;
}
