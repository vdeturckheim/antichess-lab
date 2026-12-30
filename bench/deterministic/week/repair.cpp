// Keep every solved sibling from a bounded DFPN trial. A budget failure
// supplies candidate routes for the next trial, never a draw or a proof.
#define HARD_SEED
#define SPLIT_LIBRARY
#include "shortcut/split.cpp"
#include "book.hpp"
#include <cmath>
#include <map>
#include <limits>
#include <filesystem>

namespace {
using namespace std;
struct Part {
    string path;
    vector<Part*> children;
    unsigned legalCount=0, tried=0, missing=0;
    bool targetTurn=false, unsafe=false;
    int sign=0;
    unsigned payload=0; // Saturated JSON length, only used on export.
    size_t size=0;
    Part *choice=nullptr;
    string proof;
    double price=1;
};
struct Repair {
    map<string,Part> graph;
    string root;
    unsigned target;
    ledger::Library db;
    size_t bytes=0;
    vector<Part*> gaps,parents;
    static string parent(const string &k) {
        return k.substr(0,k.size()-(k.back()>='1'&&k.back()<='8'?4:5));
    }
    Part &touch(const string &key, optional<ledger::Witness> checked={}) {
        if(!key.starts_with(root))throw runtime_error("misrouted result");
        auto [it,fresh]=graph.try_emplace(key);
        auto &p=it->second;
        if(!fresh)return p;
        p.path=key;
        if(key!=root)touch(parent(key)).children.push_back(&p);
        Replay h{{},{}};
        Start s;
        try {s=follow(key,h);}
        catch(const runtime_error &e) {
            string msg=e.what();
            if(msg!="prefix repetition" && msg!="prefix draw risk" && msg!="prefix too deep")throw;
            p.unsafe=true;return p;
        }
        p.targetTurn=unsigned(s.board.side)==target;
        p.legalCount=legal(s.board).count;
        bool opp=false;
        for(auto x:s.board.squares)if(x && color(x)!=s.board.side)opp=true;
        if(!opp || !p.legalCount) {
            p.sign=opp?1:-1;p.size=1;
            p.proof=opp?R"({"outcome":"win","children":[]})":R"({"outcome":"loss","children":[]})";
        } else if(auto hit=checked?move(checked):db.find(key,s.board)) {
            p.sign=hit->sign;p.size=hit->nodes;p.proof=move(hit->json);
            bytes+=p.proof.size();
        }
        return p;
    }
    void record(const string &k,string proof) {
        auto &p=touch(k);
        auto w=ledger::replay(k,move(proof));
        if(p.sign && p.sign!=w.sign)throw runtime_error("conflicting proof");
        if(p.sign && p.size<=w.nodes)return;
        Replay history{{},{}};
        auto s=follow(k,history);
        db.save(k,s.board,w.sign,w.nodes,w.json);
        p.size=w.nodes; p.sign=w.sign;
        bytes+=w.json.size();
        p.proof=move(w.json);
    }
    static constexpr double high=1.e20;
    static bool viable(const Part &p) {
        // This CPU queue stores histories in memory. A GPU request limit
        // must never hide an unresolved leaf from the repair graph.
        // touch() already applies depth, repetition and clock checks.
        return !p.sign && !p.unsafe;
    }
    // Legal move count comes from the independent rules. A missing child
    // or a path with draw risk can never complete a loss certificate.
    void update(Part &p) {
        if(!p.proof.empty())return;
        if(p.unsafe) {p.price=high;return;}
        Part *winner=nullptr,*best=nullptr;
        size_t n=1;
        double total=0;
        unsigned wins=0;
        for(auto *q:p.children) {
            if(q->sign<0 && (!winner || winner->size>q->size))winner=q;
            if(q->sign>0){ ++wins;n+=q->size; }
            if(!q->sign) {
                total+=q->price;
                if(!best || q->price<best->price)best=q;
            }
        }
        if(winner) {p.sign=1;p.choice=winner;p.size=winner->size+1;return;}
        if(wins==p.legalCount) {p.sign=-1;p.size=n;return;}
        if(p.sign)throw runtime_error("lost proof");
        p.choice=best;
        p.missing=p.legalCount-p.children.size();
        p.price=1+1.7*p.tried;
        if(p.targetTurn && best)p.price=best->price+.02;
        if(!p.targetTurn && !p.children.empty())p.price=total+p.missing;
    }
    void inspect(Part &p) {
        if(!viable(p))return;
        if(!p.choice || (!p.targetTurn && p.missing) || p.price>=high){
            gaps.push_back(&p);return;
        }
        parents.push_back(&p);
        if(p.targetTurn)inspect(*p.choice);
        else for(auto c:p.children)inspect(*c);
    }
    Part *next(unsigned i) {
        for(auto it=graph.rbegin();it!=graph.rend();++it)update(it->second);
        gaps.clear();parents.clear();
        auto &top=graph.at(root);
        inspect(top);
        if(viable(top) && gaps.empty())
            throw runtime_error("unresolved root without a frontier");
        sort(gaps.begin(),gaps.end(),[](Part *a,Part *b){
            return tuple(a->tried,a->path.size(),a->path)<tuple(b->tried,b->path.size(),b->path);
        });
        if(!parents.empty() && (gaps.empty() || i%7==6 || (gaps.size()>48 && i%3!=0))) {
            // A new strategy at an expensive ancestor can replace a whole cut.
            auto rank=[](Part *p){
                return log1p(p->price)/(1.+p->tried)*(p->targetTurn?1:.5);
            };
            return *max_element(parents.begin(),parents.end(),
                [&](Part *a,Part *b){return rank(a)<rank(b);});
        }
        return gaps.empty()?nullptr:gaps.front();
    }
    // A fixed base saturates after three increases and then cycles through
    // four profiles. At that point another visit may be an identical job.
    // Enumerate missing edges and search a fresh descendant instead.
    Part *redirect(Part &pivot,bool &changed) {
        vector<Part*> todo{&pivot};
        for(size_t i=0;i<todo.size();++i) {
            auto *p=todo[i];
            if(!viable(*p))continue;
            if(p->tried<7)return p;
            if(p->children.size()<p->legalCount) {
                Replay h{{},{}};
                auto board=follow(p->path,h).board;
                auto options=legal(board);
                for(int j=0;j<options.count;++j)
                    touch(p->path+Replay::uci(options.items[j]));
                changed=true;
                return nullptr; // re-run minimax, since a cache hit can close the parent
            }
            for(auto *child:p->children)if(viable(*child))todo.push_back(child);
        }
        return nullptr;
    }
    // Search alternatives at an earlier target decision as well as trying
    // to finish the existing policy. A successful switch can retire a large
    // set of obligations. Scores can only nominate a new edge to examine.
    void alternatives(ostream &out,unsigned wave) {
        vector<Part*> nodes;
        for(auto *p:parents)if(p->targetTurn && p->missing)nodes.push_back(p);
        for(auto *p:gaps)if(p->targetTurn && p->missing && p->tried)nodes.push_back(p);
        sort(nodes.begin(),nodes.end(),[wave](Part *a,Part *b) {
            if(wave%2 && a->price!=b->price)return a->price>b->price;
            if(a->path.size()!=b->path.size())return a->path.size()>b->path.size();
            return a->path<b->path;
        });
        unsigned left=48;
        for(auto *p:nodes) {
            Replay h{{},{}};
            auto b=follow(p->path,h).board;
            auto moves=legal(b);
            for(int i=0;i<moves.count;++i) {
                auto k=p->path+Replay::uci(moves.items[(i+wave)%moves.count]);
                if(graph.contains(k))continue;
                // A legal move can still repeat a board in the opening
                // prefix. Leave it unresolved without aborting the batch.
                Replay prefix{{},{}};
                try { (void)follow(k,prefix); }
                catch(const runtime_error &e) {
                    string msg=e.what();
                    if(msg=="prefix repetition" || msg=="prefix draw risk" ||
                       msg=="prefix too deep")continue;
                    throw;
                }
                out<<k<<'\t'<<p->path<<'\n';
                if(!--left)return;
            }
        }
    }
    // A saved cut consists of graph (searched edges) and variants
    // (legal alternatives submitted to the scout). An alternative only
    // joins the cut if a replayable witness now exists in the library.
    // Misses must not replace the current policy with an untried move.
    void restoreVariants(const filesystem::path &previous) {
        if(previous.filename()!="graph")return; // single-file plans have no sibling
        auto file=previous.parent_path()/"variants";
        if(!filesystem::exists(file))return;
        ifstream in(file);
        if(!in)throw runtime_error("unreadable variants");
        string line;
        while(getline(in,line)) {
            auto tab=line.find('\t');
            if(tab==line.npos || tab<=root.size())throw runtime_error("bad variant");
            auto key=line.substr(0,tab);
            auto base=line.substr(tab+1);
            if(!key.starts_with(root) || parent(key)!=base || !graph.contains(base))
                throw runtime_error("misrouted variant");
            if(graph.contains(key) || !graph.at(base).targetTurn || graph.at(base).sign)continue;
            Replay prefix{{},{}};
            auto s=follow(key,prefix);
            if(auto hit=db.find(key,s.board))touch(key,move(hit));
        }
        if(!in.eof() || in.bad())throw runtime_error("variants read error");
    }
    void nominate(const char *file) {
        // Require a generated move from an existing target parent. Reject
        // jumps across the graph even if the complete history is legal.
        ifstream in(file);
        string k;
        while(in>>k) {
            if(k.size()<=root.size() || !k.starts_with(root))throw runtime_error("wrong alternative");
            auto it=graph.find(parent(k));
            if(it==graph.end() || !it->second.targetTurn)throw runtime_error("wrong decision");
            touch(k);
        }
        if(!in.eof())throw runtime_error("bad alternatives");
    }
    void write(ostream &out,const Part& p) {
        if(!p.sign)throw runtime_error("unknown emitted");
        if(!p.proof.empty()){out<<p.proof;return;}
        out<<(p.sign>0 ? R"({"outcome":"win","children":[)" : R"({"outcome":"loss","children":[)");
        bool sep=false;
        for(auto *q:p.children) {
            if(p.sign>0 && q!=p.choice)continue;
            if(sep)out<<',';
            sep=true;
            out<<R"({"move":")"<<q->path.substr(p.path.size())<<R"(","proof":)";
            write(out,*q);
            out<<'}';
        }
        out<<"]}";
    }
    // The graph carries no proof status across restarts. Salvage a disjoint
    // cut of inferred strategies before the graph can be retired. Leaves
    // already live in the library and a solved root goes to win.tsv.
    void exportInternal(ostream &out) {
        constexpr size_t limit=8u<<20;
        auto &top=graph.at(root);
        if(top.sign)return;
        // Count compact bytes once, bottom up. Never build a large product
        // merely to discard it or repeatedly serialize its full ancestors.
        for(auto it=graph.rbegin();it!=graph.rend();++it) {
            auto &p=it->second;
            if(!p.sign || p.unsafe)continue;
            size_t n=p.proof.size();
            if(!n) {
                n=string_view(R"({"outcome":"win","children":[]})").size()+(p.sign<0);
                bool sep=false;
                for(auto *q:p.children) {
                    if(p.sign>0 && q!=p.choice)continue;
                    if(!q->payload)throw runtime_error("missing proof child");
                    n+=sep+string_view(R"({"move":"","proof":})").size()+
                       (q->path.size()-p.path.size())+q->payload;
                    sep=true;
                    if(n>limit)break;
                }
            }
            p.payload=unsigned(min(n,limit+1));
        }
        // Breadth first by actual ply (promotions add a byte). Descend
        // past oversized witnesses, but never below an exported ancestor.
        size_t left=limit;
        unsigned count=0;
        vector<const Part*> todo{&top};
        for(size_t i=0;i<todo.size() && count<128;++i) {
            const auto &p=*todo[i];
            if(p.unsafe || !p.proof.empty())continue;
            size_t row=p.path.size()+2+p.payload;
            if(!p.sign || row>left) {
                todo.insert(todo.end(),p.children.begin(),p.children.end());
                continue;
            }
            ostringstream tree;
            write(tree,p);
            if(!tree || tree.view().size()!=p.payload)throw runtime_error("bad internal size");
            auto checked=ledger::replay(p.path,move(tree).str());
            if(checked.sign!=p.sign || checked.nodes!=p.size)
                throw runtime_error("bad internal composition");
            out<<p.path<<'\t'<<checked.json<<'\n';
            left-=row;
            ++count;
        }
    }
    void ingest(istream &in) {
        string row;
        db.begin();
        while(getline(in,row)){
            auto t=row.find('\t');
            if(t==row.npos)throw runtime_error("malformed signed record");
            record(row.substr(0,t),row.substr(t+1));
        }
        if(!in.eof())throw runtime_error("read error");
        db.commit();
    }
    void attempt(Part &p,unsigned cap,unsigned profile,unsigned scale,unsigned height) {
        ++p.tried;
        Replay h{{},{}};
        auto start=follow(p.path,h);
        Compact c(cap,21,scale,0);
        c.profile=profile;c.target=target;c.cutoff=90;c.filterBishops=true;
        searchWithLibrary(c,Board(start.board),p.path);
        ostringstream unknown,known;
        Split cut{c,unknown,height};
        auto before=cout.rdbuf(known.rdbuf());
        try{cut.walk(1,p.path,start.board,0);}
        catch(...) {cout.rdbuf(before);throw;}
        cout.rdbuf(before);
        istringstream pack(move(known).str()),open(move(unknown).str());
        ingest(pack);
        string k;
        while(getline(open,k))touch(k);
        cerr<<p.path<<'\t'<<cap<<'\t'<<profile<<'\t'<<scale<<'\t'<<height<<'\t'
            <<c.expanded<<'\t'<<cut.kept<<'\t'<<cut.pending<<'\t'<<db.hits<<'\n';
    }
};
}
int main(int argc,char **argv)try {
    if(argc!=9)throw runtime_error("repair DB KEY white|black STEPS BASE PROFILE STOPTIME OUT");
    string side=argv[3];
    if(side!="black" && side!="white")throw runtime_error("bad side");
    unsigned steps=stoul(argv[4]),base=stoul(argv[5]),profile=stoul(argv[6]);
    if(steps>2000 || !base || base>80000000)throw runtime_error("budget");
    auto until=stoll(argv[7]);
    filesystem::path dest=argv[8];
    if(!filesystem::create_directory(dest))throw runtime_error("need new workdir");
    Repair r{{},argv[2],unsigned(side=="black"),ledger::Library(argv[1])};
    auto &top=r.touch(r.root);
    // The checkpoint stores search structure, never proof status. All
    // known answers must be found and replayed from the current library.
    if(auto previous=getenv("PRIOR_GRAPH")) {
        ifstream prior(previous);
        string k;unsigned tries;
        while(prior>>k>>tries) {
            auto &node=r.touch(k);
            node.tried=max(node.tried,tries);
        }
        if(!prior.eof())throw runtime_error("invalid prior graph");
        r.restoreVariants(previous);
    }
    if(auto offers=getenv("NOMINATIONS"))r.nominate(offers);
    unsigned step=0;
    while(Part *n=r.next(step)) {
        if(step>=steps || time(nullptr)>=until || r.bytes>320000000 || r.graph.size()>300000 ||
           filesystem::exists("STOP"))break;
        if(n->tried>=7) {
            bool changed=false;
            n=r.redirect(*n,changed);
            if(!n && !changed)n=r.redirect(top,changed);
            if(changed)continue;
            if(!n)break;
        }
        const unsigned profiles[]={profile,14,13,16};
        const unsigned scales[]={4,6,4,0};
        unsigned trial=n->tried%4;
        unsigned cap=min(80000000u,base*(1+min(3u,n->tried)));
        r.attempt(*n,cap,profiles[trial],scales[trial],8);
        ++step;
    }
    ofstream variants(dest/"variants");
    if(!top.sign)r.alternatives(variants,getenv("wave")?stoul(getenv("wave")):0);
    variants.close();if(!variants)throw runtime_error("variants write");
    ofstream journal(dest/"graph");
    for(auto &[k,p]:r.graph)journal<<k<<'\t'<<p.tried<<'\n';
    journal.close();if(!journal)throw runtime_error("checkpoint");
    ofstream frontier(dest/"gaps"),summary(dest/"report"),proof(dest/"win.tsv");
    for(auto *p:r.gaps)frontier<<p->path<<'\n';
    summary<<r.root<<'\t'<<side<<'\t'<<step<<'\t'<<top.sign<<'\t'<<top.size<<'\t'
        <<r.gaps.size()<<'\t'<<r.graph.size()<<'\t'<<r.db.hits<<'\t'<<r.db.inserted<<'\n';
    if(top.sign) {
        ostringstream tree;
        r.write(tree,top);
        auto w=ledger::replay(r.root,move(tree).str());
        if(w.sign!=top.sign || w.nodes!=top.size)throw runtime_error("bad composition");
        proof<<r.root<<'\t'<<w.json<<'\n';
    }
    proof.close();frontier.close();summary.close();
    if(!proof || !frontier || !summary)throw runtime_error("write error");
    if(auto mode=getenv("REPAIR_EXPORT");mode && string_view(mode)=="1") {
        ofstream internal(dest/"internal.tsv");
        r.exportInternal(internal);
        internal.close();if(!internal)throw runtime_error("internal write");
    }
} catch(const exception &e){cerr<<e.what()<<'\n';return 1;}
