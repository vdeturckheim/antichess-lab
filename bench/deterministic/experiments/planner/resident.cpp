// Keep only independently checked evidence in memory.
#define REPLAY_SUBTREE
#define ANTICHESS_COMBINE_LIBRARY
#include "../../combine/combine.cpp"
#define REUSE_EMBEDDED
#include "../../reuse/graft.cpp"
#include "bridge/replay.hpp"
#include <filesystem>
#include <charconv>
namespace {
using namespace std;
using Path = filesystem::path;
template<class F> void lines(Path file, F f) {
    ifstream in(file);
    string line;
    while(getline(in,line)) f(line);
    if(!in.eof() || in.bad()) throw runtime_error("input failure "+file.string());
}
struct Action {
    size_t gaps, attempts;
    bool noEvidence, unhinted;
    string parent,key;
    auto rank() const {return tie(gaps,attempts,noEvidence,unhinted);}
};
struct Session {
    Store book;
    map<string,string> positions,hints;
    map<string,vector<string>> children;
    set<string> roots,seen,fresh,retired;
    void load(Path file) {
        lines(file,[&](const string& row){
            auto tab=row.find('\t');
            if(tab==string::npos) throw runtime_error("bad book");
            auto k=row.substr(0,tab);
            auto p=verify(k,row.substr(tab+1));
            if(!positions.contains(k)) throw runtime_error("outside requested paths");
            auto prior=book.find(k);
            if(prior==book.end() || tie(p.nodes,p.json)<tie(prior->second.nodes,prior->second.json))
                fresh.insert(k);
            retain(book,k,move(p));
        });
    }
    static string parent(string_view k) {
        // Only validated UCI histories reach this point. A non-digit
        // suffix is the fifth byte of a promotion, including king.
        if(k.size()<=1)return {};
        size_t width=k.back()>='1' && k.back()<='8'?4:5;
        return string(k.substr(0,k.size()-width));
    }
    bool retire=false;
    bool coveredAbove(const string& k) const {
        if(retire)for(auto a=parent(k); !a.empty();a=parent(a))
            if(book.contains(a)||retired.contains(a))return true;
        return false;
    }
    void propagateChanges() {
        // Terminals were seeded at initialization. Only a new verified
        // child can now change an unresolved parent's status.
        set<string,greater<>> pending;
        auto enqueue=[&](const string& k) {
            auto a=parent(k);
            if(positions.contains(a)&&!book.contains(a))pending.insert(move(a));
        };
        for(const auto& k:fresh)enqueue(k);
        while(!pending.empty()) {
            auto k=pending.extract(pending.begin()).value();
            if(auto p=compose(k,book)) {
                retain(book,k,move(*p));
                fresh.insert(k);
                enqueue(k);
            }
        }
    }
    void propagate() {
        // A child sorts after its parent. compose checks the complete move
        // list and replays every constructed parent with its original history.
        for(auto it=positions.rbegin();it!=positions.rend();++it) {
            auto& k=it->first;
            if(book.contains(k))continue;
            if(auto p=compose(k,book)) {
                fresh.insert(k);
                retain(book,k,move(*p));
            }
        }
    }
    void output(const Path& dir) {
        ofstream add(dir/"fresh"),status(dir/"status.tsv");
        for(auto& k:fresh) add<<k<<'\t'<<book.at(k).json<<'\n';
        for(auto& k:roots) {
            status<<k<<'\t';
            if(book.contains(k)) {
                const auto& p=book.at(k);
                status<<(p.win?1:-1)<<'\t'<<p.nodes<<'\n';
            } else status<<"unknown\t0\n";
        }
        add.close();status.close();
        if(!add||!status)throw runtime_error("output failure");
        fresh.clear();
    }
    void init() {
        lines("positions.tsv",[&](const string& row){
            auto tab=row.find('\t');
            string k=row.substr(0,tab);
            Replay r{{},{}};
            auto s=follow(k,r);
            if(tab==row.npos || row.substr(tab+1)!=fen(s.board,s.clock,s.fullmove) ||
               !positions.emplace(k,row.substr(tab+1)).second)
                throw runtime_error("bad position");
            auto moves=legal(s.board);
            auto& next=children[k];
            for(int i=0;i<moves.count;++i)next.push_back(k+Replay::uci(moves.items[i]));
        });
        retire=filesystem::exists("followup");
        // A sibling worker may have proved an ancestor absent from this
        // two-ply index. Replay from move one even for a pruning hint.
        // Never infer a result for histories we stop scheduling.
        if(retire && filesystem::exists("ancestors.tsv")) {
            lines("ancestors.tsv",[&](const string& row){
                auto tab=row.find('\t');
                if(tab==string::npos)throw runtime_error("bad ancestor row");
                auto key=row.substr(0,tab);
                verify(key,row.substr(tab+1));
                retired.insert(move(key));
            });
            cerr<<"verified ancestors "<<retired.size()<<'\n';
        }
        if(retire && filesystem::exists("ancestor.dag")) {
            ifstream keyFile("ancestor.key");
            string key;
            if(!getline(keyFile,key)||keyFile.peek()!=EOF)throw runtime_error("bad DAG key");
            replayBlack(key,"ancestor.dag",cerr);
            retired.insert(move(key));
        }
        lines("roots",[&](const string& k){
            if(!positions.contains(k)||!roots.insert(k).second)throw runtime_error("bad root");
        });
        if(roots.empty())throw runtime_error("no roots");
        lines("hints.tsv",[&](const string& row){
            auto a=row.find('\t'),b=row.rfind('\t');
            string root=row.substr(0,a),hint=row.substr(b+1);
            if(a==b || !roots.contains(root) || row.substr(a+1,b-a-1)!=positions.at(root)
                || hints.contains(root))throw runtime_error("bad root hint");
            const auto& keys=children.at(root);
            if(hint!="-" && find(keys.begin(),keys.end(),root+hint)==keys.end())
                throw runtime_error("illegal suggestion");
            hints[root]=root+hint;
        });
        lines("tried.txt",[&](const string& k){seen.insert(k);});
        // Imported transpositions may still be absent from the graph.
        // Include them in the initial audited remap, just once per run.
        load("base.tsv");
        propagate();
        output("initial");
    }
    size_t plan(const Path& dir,size_t limit) {
        vector<Action> actions;
        map<string,size_t> usage;
        for(auto& k:roots) {
            if(book.contains(k)||retired.contains(k)||coveredAbove(k))continue;
            for(auto& parent:children.at(k)) {
                if(book.contains(parent)||!positions.contains(parent))continue;
                vector<string> todo;
                size_t attempts=0,known=0;
                bool blocked=false;
                for(auto& task:children.at(parent)) {
                    if(!positions.contains(task)) {blocked=true;break;}
                    if(auto it=book.find(task);it!=book.end()) {
                        if(!it->second.win) {blocked=true;break;}
                        ++known;
                    } else if(seen.contains(task))++attempts;
                    else todo.push_back(task);
                }
                if(blocked)continue;
                for(auto& task:todo) {
                    ++usage[positions.at(task)];
                    actions.push_back({todo.size()+attempts,attempts,known==0,
                                       hints[k]!=parent,parent,task});
                }
            }
        }
        // Interleave siblings so a refutation can retire a route next wave.
        sort(actions.begin(),actions.end(),[&](const Action& a,const Action& b){
            if(a.rank()!=b.rank())return a.rank()<b.rank();
            const auto x=usage.at(positions.at(a.key)),y=usage.at(positions.at(b.key));
            if(x!=y)return x>y;
            return a.key<b.key;
        });
        ofstream out(dir/"tasks.txt");
        set<string> boards;
        size_t n=0;
        while(n<limit) {
            auto before=n;
            set<string> parents;
            for(auto& a:actions) {
                const auto& f=positions.at(a.key);
                if(boards.contains(f)||!parents.insert(a.parent).second)continue;
                out<<a.key<<'\n'; boards.insert(f);
                if(++n==limit)break;
            }
            if(before==n)break;
        }
        out.close();
        if(!out)throw runtime_error("task write failed");
        cerr<<"available "<<actions.size()<<" boards "<<usage.size()<<" selected "<<n<<'\n';
        return n;
    }
    // Index destinations just once per worker. Only matching proposals
    // survive each round, and every new path still needs full replay.
    void attach(const Path& dir) {
        if(targets.empty())indexTargets("positions.tsv");
        collectMatches((dir/"search/proofs.tsv").string());
        ofstream out(dir/"gained");
        for(auto& t:targets)if(!t.proof.empty()) {
            out<<t.key<<'\t'<<t.proof<<'\n';
            t.proof.clear();
        }
        out.close();
        if(!out)throw runtime_error("cannot write matches");
    }
    void accept(const Path& dir,bool resume) {
        lines(dir/"tasks.txt",[&](const string& k){
            if(!positions.contains(k)||!seen.insert(k).second)throw runtime_error("bad attempted key");
        });
        load(dir/(resume?"fresh":"gained"));
        // A completed step contains every parent it closed. Replay those
        // records directly, including smaller replacements for old proofs.
        if(!resume && !fresh.empty())propagateChanges();
        if(!resume)output(dir);
        fresh.clear();
    }
};
}
int main(int argc,char** argv) try {
    if(argc!=2)throw runtime_error("usage: resident batch-size");
    unsigned limit=0;
    string arg=argv[1];
    auto [p,ec]=from_chars(arg.data(),arg.data()+arg.size(),limit);
    if(ec!=errc{} || p!=arg.data()+arg.size() || !limit || limit>1024)
        throw runtime_error("invalid batch size");
    Session session;
    session.init();
    cout<<"ready"<<endl;
    string cmd,path;
    while(cin>>cmd>>path) {
        if(cmd=="plan")cout<<session.plan(path,limit)<<endl;
        else if(cmd=="resume" || cmd=="close" || cmd=="attach") {
            if(cmd=="attach")session.attach(path);
            session.accept(path,cmd=="resume");
            cout<<"ok"<<endl;
        } else throw runtime_error("unknown command");
    }
    return cin.eof() && cout ? 0 : 1;
} catch(const exception& e) {
    cerr<<e.what()<<'\n';
    return 2;
}
