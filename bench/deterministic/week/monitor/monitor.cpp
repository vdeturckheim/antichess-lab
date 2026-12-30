// Read the worker's checkpoint as hints. Reconstruct every prefix from the
// initial board and replay every strategy with the independent checker.
#define ANTICHESS_COMBINE_LIBRARY
#include "../../combine/combine.cpp"
#include <filesystem>
#include <sys/stat.h>
#include <charconv>

namespace {
namespace fs = std::filesystem;
using namespace std;

void require(bool ok, string message) {
    if (!ok) throw runtime_error(message);
}

long long number(string_view text) {
    long long n;
    auto [p, err] = from_chars(text.data(), text.data()+text.size(), n);
    require(err == errc{} && p == text.data()+text.size(), "bad number");
    return n;
}

vector<string> fields(const string& line, size_t count) {
    istringstream in(line);
    vector<string> row;
    for (string s; getline(in, s, '\t');) row.push_back(s);
    require(row.size() == count, "wrong field count");
    return row;
}

template<class F>
void rows(const fs::path& path, F visit) {
    ifstream file(path);
    require(file.good(), "missing input: "+path.string());
    for (string s; getline(file, s);) {
        require(!file.eof(), "incomplete row");
        visit(s);
    }
    require(file.eof() && !file.bad(), "read error");
}

const string prefix="xc2c4b7b5c4b5d7d6";
const set<string> moves={"b1a3","d1c2","d1a4","a2a3","a2a4","b2b3","b2b4","f2f4","g2g4","b5b6"};
using Keys=set<string>;

string position(const string& key, Keys* children=nullptr) {
    Replay r{{},{}};
    auto p=follow(key,r);
    if (children) {
        auto m=legal(p.board);
        for(int i=0;i<m.count;++i) children->insert(key+Replay::uci(m.items[i]));
    }
    return fen(p.board,p.clock,p.fullmove);
}

// Index only shallow keys. Read complete rows up to the size sampled at
// start, and resume at the last complete newline. Cache hits are hints too:
// seek back to the row, compare the key, then run independent full replay.
struct Journal {
    ifstream file;
    map<string,long long> offsets;
    Journal(const fs::path& path, const fs::path& previous, const Keys* selection=nullptr) : file(path) {
        struct stat st{};
        require(file && stat(path.c_str(),&st)==0, "journal unavailable");
        string id=to_string(st.st_dev)+"-"+to_string(st.st_ino);
        long long pos=0;
        if (!previous.empty()) {
            ifstream cache(previous/"offsets");
            string old;
            require((cache>>old>>pos) && id==old && pos>=0 && pos<=st.st_size,
                    "journal replaced or truncated; start a fresh capture directory");
            for(string key; cache>>key;) {
                long long at;
                require((cache>>at) && at>=0 && at<pos, "bad offset cache");
                offsets.emplace(key,at);
            }
            require(cache.eof() && !cache.bad(),"bad offset cache");
        }
        file.seekg(pos);
        string line;
        while(pos<st.st_size) {
            getline(file,line);
            require(!file.bad() && (!file.fail() || file.eof()),"journal read failure");
            long long next=pos+line.size()+1;
            if (next>st.st_size || file.eof()) break;
            auto tab=line.find('\t');
            require(tab!=string::npos && tab>0 && tab+1<line.size(),"bad journal framing");
            if(selection ? selection->contains(line.substr(0,tab)) : tab<=29)
                offsets[line.substr(0,tab)]=pos;
            pos=next;
        }
        struct stat after{};
        require(stat(path.c_str(),&after)==0 && st.st_ino==after.st_ino &&
                st.st_dev==after.st_dev && after.st_size>=st.st_size,"unstable journal");
        ofstream out("offsets");
        out<<id<<'\t'<<pos<<'\n';
        for(auto& [key,at]:offsets) out<<key<<'\t'<<at<<'\n';
        require(bool(out.flush()),"offset cache write");
        cout<<"journal_bytes\t"<<st.st_size<<"\ndeferred_tail_bytes\t"<<st.st_size-pos<<'\n';
    }
    string read(const string& key) {
        require(offsets.contains(key),"missing journal strategy "+key);
        file.clear();
        file.seekg(offsets.at(key));
        string line;
        require(getline(file,line) && !file.eof() && line.starts_with(key+"\t"),"stale journal offset");
        return line.substr(key.size()+1);
    }
};

struct Hint {
    int sign;
    long long gaps, nodes;
    string source;
};

int sign(const Proof& p) { return p.win ? 1 : -1; }

void report(const Keys& seeds, const Store& proofs, const Store& previous, const Keys& joined) {
    ofstream summary("roots.tsv"), status("status.tsv"), book("proofs.tsv"), delta("closures.tsv");
    for(auto& [key,p]:previous)
        require(proofs.contains(key) && sign(proofs.at(key))==sign(p),"lost verified proof "+key);
    for(auto& key:seeds) {
        Keys children;
        position(key,&children);
        int white=0,black=0;
        auto emit=[&](const string& path) {
            auto it=proofs.find(path);
            status<<path<<'\t';
            if(it==proofs.end()) { status<<"0\t0\n";return 0; }
            auto& p=it->second;
            status<<sign(p)<<'\t'<<p.nodes<<'\n';
            book<<path<<'\t'<<p.json<<'\n';
            if(!previous.contains(path))
                delta<<path<<'\t'<<sign(p)<<'\t'<<p.nodes<<'\t'
                     <<(joined.contains(path)?"composed":"replayed")<<'\n';
            return sign(p);
        };
        int result=emit(key);
        for(auto& child:children) {
            int value=emit(child);
            white+=value==1;
            black+=value==-1;
        }
        summary<<key<<'\t'<<result<<'\t'<<children.size()<<'\t'<<white<<'\t'
               <<black<<'\t'<<children.size()-white-black<<'\n';
    }
    require(summary.flush() && status.flush() && book.flush() && delta.flush(),"output write");
}

void run(const fs::path& lane, const fs::path& previous) {
    Keys seeds,targets;
    rows(lane/"seed",[&](const string& line){
        auto f=fields(line,2);
        require(f[0].starts_with(prefix) && moves.contains(f[0].substr(prefix.size())) &&
                seeds.insert(f[0]).second && f[1]==position(f[0],&targets),"invalid seed");
    });
    require(!seeds.empty(),"no seeds");
    targets.insert(seeds.begin(),seeds.end());
    Journal journal(lane/"trees/certificates.tsv",previous);
    map<string,Hint> hints;
    Store proofs,prior;
    Keys joined;
    if(!previous.empty()) rows(previous/"proofs.tsv",[&](const string& line){
        auto f=fields(line,2);
        require(targets.contains(f[0]),"previous seed changed");
        retain(prior,f[0],verify(f[0],move(f[1])));
    });
    rows("wave.tsv",[&](const string& line) {
        auto f=fields(line,7);
        auto& key=f[0];
        if(key.size()>29) return;
        auto value=number(f[1]), gaps=number(f[2]),degree=number(f[3]),nodes=number(f[4]);
        Keys legal;
        require(seeds.contains(key.substr(0,21)) && position(key,&legal)==f[6] &&
                degree==(long long)legal.size() && value>=-1 && value<=1 && gaps<=degree &&
                (value ? (nodes>0 && !f[5].empty()) : (!nodes && f[5].empty() && gaps>=0)),
                "invalid checkpoint row "+key);
        require(hints.emplace(key,Hint{int(value),gaps,nodes,f[5]}).second,"duplicate row "+key);
    });
    for(auto& key:seeds) {
        require(hints.contains(key),"missing seed "+key);
        Keys children;
        position(key,&children);
        int gaps=0;
        for(auto& child:children) {
            require(hints.contains(child),"missing reply "+child);
            gaps+=!hints.at(child).sign;
        }
        require(hints.at(key).sign || gaps==hints.at(key).gaps,"mismatched open count "+key);
    }
    for(auto& [key,h]:hints) {
        if(!h.sign) continue;
        auto name=fs::path(h.source).filename().string();
        string json,alias;
        if(name.starts_with("certificates.tsv#")) {
            alias=name.substr(string("certificates.tsv#").size());
            json=journal.read(alias);
        } else {
            require(name.ends_with(".json"),"unexpected source "+key);
            alias=name.substr(0,name.size()-5);
            rows(lane/"trees-joined"/name,[&](const string& line){
                require(json.empty(),"multi-line joined proof");
                json=line;
            });
        }
        require(key==alias || position(key)==position(alias),"mismatched source history "+key);
        auto p=verify(key,move(json));
        require(sign(p)==h.sign && p.nodes==size_t(h.nodes),"sign or size mismatch "+key);
        retain(proofs,key,move(p));
    }
    // The worker may cap joined proofs. Try uncapped composition independently
    // for both layers. Never infer a result from gaps or candidate counters.
    for(auto it=targets.rbegin();it!=targets.rend();++it) {
        if(auto p=compose(*it,proofs)) {
            if(!proofs.contains(*it)) joined.insert(*it);
            retain(proofs,*it,move(*p));
        }
    }
    // For an unresolved White turn after a Black reply, every verified
    // child must be a Black win. The missing child in a one-gap row will
    // decide its parent either way. Record the sibling evidence separately.
    ofstream gates("gates.tsv"),support("support.tsv");
    for(auto& key:targets) {
        if(key.size()!=25 || proofs.contains(key)) continue;
        Keys children,missing;
        position(key,&children);
        for(auto& child:children) {
            if(!proofs.contains(child)) missing.insert(child);
            else {
                const auto& p=proofs.at(child);
                require(p.win,"unpropagated child loss "+child);
                support<<child<<'\t'<<p.json<<'\n';
            }
        }
        require(!missing.empty(),"unpropagated child set "+key);
        for(auto& child:missing)
            gates<<missing.size()<<'\t'<<children.size()<<'\t'<<key<<'\t'<<child<<'\t'
                 <<position(child)<<'\n';
    }
    require(gates.flush() && support.flush(),"gate output write");
    cout<<"checked_or_composed_through_ply_7\t"<<proofs.size()<<"\n";
    report(seeds,proofs,prior,joined);
}

void merge(int argc,char** argv) {
    Keys seeds,joined;
    Store proofs;
    for(int i=2;i<argc;++i) {
        fs::path source=argv[i];
        Keys local;
        rows(source/"roots.tsv",[&](const string& s){
            auto f=fields(s,6);
            require(f[0].starts_with(prefix) && moves.contains(f[0].substr(prefix.size())) &&
                    seeds.insert(f[0]).second,"unexpected or repeated seed");
            local.insert(f[0]);
        });
        rows(source/"proofs.tsv",[&](const string& s){
            auto f=fields(s,2);
            require((f[0].size()==21 || f[0].size()==25) && local.contains(f[0].substr(0,21)),
                    "unexpected proof");
            retain(proofs,f[0],verify(f[0],move(f[1])));
        });
    }
    require(seeds.size()==moves.size(),"incomplete coverage");
    for(auto& seed:seeds) if(auto p=compose(seed,proofs)) {
        if(!proofs.contains(seed)) joined.insert(seed);
        retain(proofs,seed,move(*p));
    }
    report(seeds,proofs,{},joined);
}

// Ignore move counters only for candidate retrieval. The verifier still
// uses the actual clock and all visited boards for *each* target path.
string boardKey(const string& s) {
    auto end=s.rfind(' ');
    require(end!=string::npos && end>0,"bad inventory FEN");
    end=s.rfind(' ',end-1);
    require(end!=string::npos,"bad inventory FEN");
    return s.substr(0,end);
}

string parentOf(const string& key) {
    if(key.size()<=4) return {};
    size_t width=(key.back()>='1' && key.back()<='8')?4:5;
    return key.substr(0,key.size()-width);
}

// A newly proved parent often contains the only stored copy of its
// child's strategy. Extract just a candidate from the compact JSON dialect.
// No trust is placed in this parser. The exact extracted string must
// independently pass full replay at the requested history.
string childCandidate(const string& parent,const string& uci) {
    string token="{\"move\":\""+uci+"\",\"proof\":";
    int depth=0;
    for(size_t i=0;i<parent.size();++i) {
        if(parent[i]=='{') {
            if(++depth!=2 || parent.compare(i,token.size(),token)) continue;
            size_t start=i+token.size();
            for(size_t j=start;j<parent.size();++j) {
                if(parent[j]=='{') ++depth;
                if(parent[j]=='}' && --depth==2) return parent.substr(start,j+1-start);
            }
            return {};
        }
        if(parent[i]=='}') --depth;
    }
    return {};
}

void lookup(const fs::path& lane,const fs::path& requests) {
    map<string,Keys> targets,sources;
    Keys wanted;
    rows(requests,[&](const string& key) {
        auto id=boardKey(position(key));
        targets[id].insert(key);
        sources[id].insert(key);
        wanted.insert(key);
    });
    require(!targets.empty(),"empty lookup");
    auto inventory=lane/"all.tsv";
    auto end=fs::file_size(inventory);
    ifstream file(inventory);
    string line;
    size_t bytes=0;
    while(bytes<end) {
        require(bool(getline(file,line)),"inventory truncated");
        bytes+=line.size()+1;
        if(bytes>end || file.eof()) break;  // writer is appending
        auto tab=line.find('\t');
        require(tab!=string::npos,"malformed inventory");
        auto id=boardKey(line.substr(tab+1));
        if(!targets.contains(id)) continue;
        auto key=line.substr(0,tab);
        // Never resolve untrusted path components from the inventory.
        if(!key.starts_with('x') || key.find_first_not_of("xabcdefgh12345678nbrqk")!=string::npos)
            continue;
        sources[id].insert(key);
        wanted.insert(key);
    }
    for(auto& [id,keys]:sources) for(auto& key:keys)
        if(auto parent=parentOf(key); !parent.empty()) wanted.insert(parent);
    Journal journal(lane/"trees/certificates.tsv",{},&wanted);
    ofstream matches("matches.tsv"),book("proofs.tsv"),unknown("unknown"),bad("rejected.tsv");
    for(auto& [id,paths]:targets) for(auto& target:paths) {
        Store checked;
        for(auto& source:sources.at(id)) {
            auto attempt=[&](const string& candidate,const string& kind,string json){
                if(candidate!=source) {
                    json=childCandidate(json,source.substr(candidate.size()));
                    if(json.empty()) return;
                }
                optional<Proof> p;
                try { p=verify(target,move(json)); }
                catch(const runtime_error&) {
                    bad<<target<<'\t'<<candidate<<'\t'<<kind<<'\n';
                    return;
                }
                matches<<target<<'\t'<<candidate<<'\t'<<kind<<'\t'<<sign(*p)<<'\t'<<p->nodes<<'\n';
                retain(checked,target,move(*p));
            };
            for(auto& candidate:{source,parentOf(source)}) {
                if(candidate.empty()) continue;
                if(journal.offsets.contains(candidate))
                    attempt(candidate,"direct",journal.read(candidate));
                auto path=lane/"trees-joined"/(candidate+".json");
                if(candidate.size()<=250 && fs::is_regular_file(path)) {
                    ifstream f(path);
                    string json;
                    if(!getline(f,json) || f.peek()!=EOF || f.bad()) json.clear();
                    attempt(candidate,"joined",move(json));
                }
            }
        }
        if(checked.empty()) unknown<<target<<'\n';
        else book<<target<<'\t'<<checked.at(target).json<<'\n';
    }
    require(matches.flush() && book.flush() && unknown.flush() && bad.flush(),"lookup write");
}
} // namespace

int main(int argc,char** argv) try {
    if(argc==4 && string_view(argv[1])=="lookup") lookup(argv[2],argv[3]);
    else if(argc>=3 && string_view(argv[1])=="merge") merge(argc,argv);
    else if(argc==3) run(argv[1],argv[2]);
    else throw runtime_error("usage: monitor LANE PREVIOUS_OR_EMPTY | monitor merge SNAPSHOTS... | monitor lookup LANE KEYS");
    return 0;
} catch(const std::exception& e) {
    std::cerr<<e.what()<<'\n';
    return 1;
}
