// A Black strategy after 1.c4, partitioned at White's third move.
// Verify each arm in its own history. Crossing between independently
// proved policies at a transposition can introduce a draw or a cycle.
#define ANTICHESS_CHECK_LIBRARY
#include "../../check.cpp"
#define CERT_LIBRARY
#define CERT_WIDE
#include "../../../hard-search/check-dag.cpp"

#include <charconv>
#include <filesystem>
#include <map>
#include <spanstream>
#include <fcntl.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>

namespace strategy {
using namespace std;
namespace fs = std::filesystem;
using Count = cert::TreeSize;

void require(bool condition,const string& message) {
    if(!condition) throw runtime_error(message);
}
string decimal(Count n) {
    string text;
    do {text+=char('0'+n%10);n/=10;} while(n);
    reverse(text.begin(),text.end());
    return text;
}

struct Plan {
    string anchor;
    vector<string> arms;
    unsigned trunk;
    string header() const { return "antichess-black-v1\t"+anchor; }
};

void interior(const Position& p) {
    bool enemy=false;
    for(auto pc:p.squares) if(pc && color(pc)!=p.side) enemy=true;
    require(enemy && legal(p).count,"terminal trunk");
}

Plan branch(const string& key,unsigned trunk) {
    Replay history{{},{}};
    auto root=follow(key,history);
    require(!root.board.side,"branch requires White to move");
    interior(root.board);
    auto moves=legal(root.board);
    Plan plan{key,{},trunk};
    for(int i=0;i<moves.count;++i)
        plan.arms.push_back(key+Replay::uci(moves.items[i]));
    sort(plan.arms.begin(),plan.arms.end());
    return plan;
}

// Black chooses b5 and d6. White must play cxb5 between those choices.
// The public CLI has no FEN, alternative prefix or subset override.
Plan opening() {
    const string c4="xc2c4",b5=c4+"b7b5",capture=b5+"c4b5";
    for(auto& key:{c4,b5,capture}) {
        Replay history{{},{}};
        auto p=follow(key,history).board;
        interior(p);
        if(key==b5) {
            auto forced=legal(p);
            require(!p.side && forced.count==1 && Replay::uci(forced.items[0])=="c4b5",
                    "uncovered White second move");
        } else require(p.side,"expected Black trunk move");
    }
    auto plan=branch(capture+"d7d6",4);
    require(plan.arms.size()==22,"unexpected White third moves");
    return plan;
}

struct Result {Count expanded; size_t states; bool black=true;};

// cert::Replay checks all reachable DAG states, cycles, irreversible
// breaks, loss of EP rights and maximum quiet suffix along every path.
// Also exclude a return to ANY prefix board, ignoring the EP byte, just
// as the JSON replay does. Probing the exact state table avoids expansion.
Result dag(const Start& root,const vector<Position>& ancestors,string_view data) {
    // cert::Replay reads one choice with getline. Bound each line first
    // so malformed payloads cannot turn that into a full-arm allocation.
    for(auto tail=data;!tail.empty();) {
        auto e=tail.find('\n');
        auto width=e==tail.npos?tail.size():e;
        require(width==4 || width==5,"invalid DAG move length");
        if(e==tail.npos) break;
        tail.remove_prefix(e+1);
    }
    ispanstream in(data);
    cert::Replay graph{in,{},{}};
    auto stats=graph.verify(root.board,root.clock);
    require(ancestors.size()+stats.height<=512,"DAG path exceeds replay depth");
    for(auto p:ancestors) {
        for(int ep=-1;ep<64;++ep) {
            p.ep=ep;
            require(!graph.states.contains(cert::identity(p)),"DAG revisits prefix board");
        }
    }
    return {stats.size,graph.states.size()};
}

Result replay(const string& key,const string& mode,string_view bytes) {
    Replay history{{},{}};
    auto root=follow(key,history);
    require(root.board.side,"arm must start with Black to move");
    if(mode=="dag") return dag(root,history.path,bytes);
    require(mode=="json","unsupported arm format");
    if(bytes.ends_with('\n')) bytes.remove_suffix(1);
    history.json=bytes;
    bool black=history.check(root.board,root.clock);
    require(history.json.empty(),"trailing JSON bytes");
    return {history.nodes,0,black};
}

// The full bundle need not fit in memory. Only the current payload is
// mapped. The array-board checker reads JSON in place, with no DOM.
struct Input {
    int fd;
    uint64_t size=0,pos=0;
    explicit Input(const fs::path& path):fd(open(path.c_str(),O_RDONLY)) {
        struct stat st{};
        if(fd<0 || fstat(fd,&st) || !S_ISREG(st.st_mode) || st.st_size<0) {
            if(fd>=0) close(fd);
            throw runtime_error("cannot open regular input "+path.string());
        }
        size=st.st_size;
    }
    Input(const Input&)=delete;
    ~Input(){close(fd);}
    string line() {
        char buf[256];
        auto n=pread(fd,buf,sizeof buf,pos);
        require(n>0,"missing bundle header");
        string_view s(buf,n);
        auto e=s.find('\n');
        require(e!=s.npos,"invalid bundle header");
        pos+=e+1;
        return string(s.substr(0,e));
    }
    Result arm(const string& key,const string& mode,uint64_t count) {
        require(pos<=size && count<=size-pos,"truncated payload");
        if(!count) return replay(key,mode,{});
        auto page=sysconf(_SC_PAGESIZE);
        require(page>0,"invalid page size");
        uint64_t offset=pos%page;
        auto end=count+offset;
        require(end<=numeric_limits<size_t>::max(),"arm too large");
        void* base=mmap(nullptr,end,PROT_READ,MAP_PRIVATE,fd,pos-offset);
        require(base!=MAP_FAILED,"cannot map payload");
        struct Mapping {
            void* start;size_t len;
            ~Mapping(){munmap(start,len);}
        } scope{base,size_t(end)};
        madvise(base,end,MADV_SEQUENTIAL);
        pos+=count;
        return replay(key,mode,{static_cast<const char*>(base)+offset,size_t(count)});
    }
};

struct Source {fs::path path;string mode;uint64_t offset,bytes;};
using Sources=map<string,Source>;

Sources inspect(const Plan& plan,const fs::path& dir,const fs::path& book={}) {
    Sources found;
    for(auto& file:fs::directory_iterator(dir)) {
        auto name=file.path();
        auto ext=name.extension().string(),key=name.stem().string();
        require(file.is_regular_file() && (ext==".dag" || ext==".json") &&
                binary_search(plan.arms.begin(),plan.arms.end(),key),"unexpected file "+name.string());
        require(found.emplace(key,Source{name,ext.substr(1),0,file.file_size()}).second,"duplicate arm "+key);
    }
    // Optional key<TAB>JSON book from a checked monitor or worker. Index
    // offsets only. Deep descendants and other roots do not cover an arm.
    if(!book.empty()) {
        ifstream file(book,ios::binary);
        require(file.good(),"cannot open strategy book");
        while(file.peek()!=EOF) {
            char label[4096];
            file.getline(label,sizeof label,'\t');
            require(file.good() && file.gcount()>1,"missing book key or tab");
            string key(label,size_t(file.gcount()-1));
            require(key.starts_with('x') && !key.contains('\n'),"bad book key");
            auto offset=file.tellg();
            file.ignore(numeric_limits<streamsize>::max(),'\n');
            require(offset>=0 && file.good() && file.gcount()>1,"incomplete proof row");
            if(!binary_search(plan.arms.begin(),plan.arms.end(),key)) continue;
            Source src{book,"json",uint64_t(offset),uint64_t(file.gcount()-1)};
            require(found.emplace(key,move(src)).second,"duplicate arm "+key);
        }
        require(file.eof() && !file.bad(),"book read failure");
    }
    return found;
}

struct Report {
    ostringstream rows;
    Count total=0;
    size_t covered=0,white=0;
    void record(const string& key,const string& mode,Result r) {
        require(r.expanded<=numeric_limits<Count>::max()-total,"total count overflow");
        total+=r.expanded;
        ++covered;
        white+=!r.black;
        rows<<key<<(r.black?"\tblack\t":"\twhite\t")<<mode<<'\t'<<decimal(r.expanded)<<'\t';
        if(mode=="dag") rows<<r.states;
        else rows<<'-';
        rows<<'\n';
    }
    void print(const Plan& plan,bool sealed) {
        require(bool(cout<<rows.str()<<flush),"report write");
        cerr<<"checked "<<covered<<'/'<<plan.arms.size()<<" arms, "<<covered-white
            <<" Black wins, "<<white<<" White wins, "<<decimal(total)<<" expanded arm nodes\n";
        if(white) cerr<<"this Black strategy is refuted\n";
        if(sealed) cerr<<"verified Black strategy after 1.c4 with "
                       <<decimal(total+plan.trunk)<<" expanded nodes including trunk\n";
    }
};

Report report(const Plan& plan,const Sources& files) {
    Report progress;
    for(auto& key:plan.arms) {
        if(!files.contains(key)) {progress.rows<<key<<"\tunknown\t-\t-\t-\n";continue;}
        auto& src=files.at(key);
        Input in(src.path);
        in.pos=src.offset;
        try {progress.record(key,src.mode,in.arm(key,src.mode,src.bytes));}
        catch(const exception& e){throw runtime_error(key+": "+e.what());}
    }
    return progress;
}

// A bundle has one canonical, length-delimited record per legal White
// move. Regenerate that move list instead of trusting the manifest.
Report verify(const Plan& plan,const fs::path& path) {
    Input input(path);
    require(input.line()==plan.header(),"incorrect route");
    Report checked;
    for(auto& key:plan.arms) {
        string line=input.line();
        require(line.starts_with(key+"\t"),"wrong or missing arm "+key);
        auto sep=line.find('\t',key.size()+1);
        require(sep!=string::npos,"missing payload length");
        auto mode=line.substr(key.size()+1,sep-key.size()-1);
        uint64_t n=0;
        auto last=line.data()+line.size();
        auto [ptr,err]=from_chars(line.data()+sep+1,last,n);
        require(err==errc{} && ptr==last,"invalid payload length");
        try {
            auto result=input.arm(key,mode,n);
            require(result.black,"refuted by White");
            checked.record(key,mode,result);
        }
        catch(const exception& e){throw runtime_error(key+": "+e.what());}
    }
    require(input.pos==input.size,"trailing bundle bytes");
    require(checked.total<=numeric_limits<Count>::max()-plan.trunk,"trunk count overflow");
    return checked;
}

// Verify what will actually be published. A partial or failed build
// cannot become the requested file, and existing files are never replaced.
Report build(const Plan& plan,const Sources& files,const fs::path& output) {
    require(files.size()==plan.arms.size(),"missing arms; run report for coverage");
    string temp=output.string()+".tmp.XXXXXX";
    int fd=mkstemp(temp.data());
    require(fd>=0,"cannot create staging file");
    struct Cleanup {string& name; ~Cleanup(){unlink(name.c_str());}} cleanup{temp};
    close(fd);
    ofstream out(temp,ios::binary);
    out<<plan.header()<<'\n';
    for(auto& key:plan.arms) {
        auto& src=files.at(key);
        ifstream file(src.path,ios::binary);
        file.seekg(src.offset);
        require(file.good(),"missing input "+key);
        out<<key<<'\t'<<src.mode<<'\t'<<src.bytes<<'\n';
        for(auto left=src.bytes;left;) {
            char chunk[65536];
            auto n=min<uint64_t>(left,sizeof chunk);
            require(file.read(chunk,n) && out.write(chunk,n),"copy failure "+key);
            left-=n;
        }
    }
    out.close();
    require(!out.fail(),"bundle write");
    auto checked=verify(plan,temp);
    fs::create_hard_link(temp,output);
    return checked;
}
} // namespace strategy

#ifndef ANTICHESS_FINAL_LIBRARY
int main(int argc,char** argv) try {
    auto plan=strategy::opening();
    if((argc==3 || argc==4) && string_view(argv[1])=="report")
        strategy::report(plan,strategy::inspect(plan,argv[2],argc==4?argv[3]:"")).print(plan,false);
    else if((argc==4 || argc==5) && string_view(argv[1])=="build")
        strategy::build(plan,strategy::inspect(plan,argv[2],argc==5?argv[4]:""),argv[3]).print(plan,true);
    else if(argc==3 && string_view(argv[1])=="verify")
        strategy::verify(plan,argv[2]).print(plan,true);
    else throw runtime_error("usage: assemble report DIR [BOOK] | build DIR NEW.bundle [BOOK] | verify FILE");
    return 0;
} catch(const std::exception& e) {
    std::cerr<<e.what()<<'\n';
    return 1;
}
#endif
