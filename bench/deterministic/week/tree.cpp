// A persistent proof-number tree over batches of independent exact searches.
// Imported signs can steer the tree. Only a separately reconstructed witness
// can settle a public goal. Every node belongs to a particular move history.
#define ANTICHESS_CHECK_LIBRARY
#include "../check.cpp"
#include "book.hpp"
#include <cmath>
#include <deque>
#include <filesystem>
#include <map>
#include <unordered_map>
#include <iomanip>
#include <random>
#include <set>

namespace {
using namespace std;
using Path = filesystem::path;
constexpr double infCost = 1e60;
unsigned config(const char* name, unsigned value, unsigned maximum) {
    if (auto s=getenv(name)) {
        size_t end=0;
        auto n=stoul(s,&end);
        if (s[end] || !n || n>maximum) throw runtime_error(name);
        return n;
    }
    return value;
}
struct Prior {
    int sign=0;
    unsigned pn=0, dn=0, effort=0;
};
struct Node {
    string key;
    unsigned parent=0, first=0, count=0;
    unsigned busy=0, work=0, visits=0;
    int sign=0;
    bool tested=false, blocked=false, sealed=false;
    double pn=1, dn=1;
    void estimate(unsigned p, unsigned d, unsigned cost) {
        // Raw proof numbers depend on search budget. Transfer direction
        // and relative difficulty, not the number of allocated slots.
        double odds=clamp((p+1.)/(d+1.),1./4096,4096.);
        double weight=clamp(sqrt((cost+1.)/12000.),1.,12.);
        pn=weight*pow(odds,0.42);
        dn=weight*pow(odds,-0.42);
        tested=true;
    }
};
struct Search {
    deque<Node> nodes{1};
    unordered_map<string,Prior> base;
    vector<unsigned> roots;
    map<string,vector<unsigned>> pending;
    unordered_map<string,string> fenToKey;
    vector<unsigned> changes;
    // Retain only IDs between batches. Reconstruct bounded secondary cuts
    // once at shutdown, independently of the mandatory opening witnesses.
    vector<unsigned> composed;
    unsigned warm=config("WARM",4,8);
    unsigned cap=config("TREE_NODES",2600000,16000000);
    unsigned maxBytes=config("MAX_BYTES",185,214);
    unsigned batch=config("WIDTH",320,480);
    unsigned seed=config("RNG",17,10000000);
    unsigned mode=config("MODE",1,3);
    unsigned round=0, sequence=0, skips=0;
    mt19937 rng{seed};
    bool loading=true;
    unique_ptr<ledger::Library> db;
    unordered_map<string,int> wants;
    map<string,string> notationOf;
    bool probe(unsigned id,const Start &s){
        if(!db)return false;
        auto &n=nodes[id];
        auto h=db->find(n.key,s.board);
        if(!h)return false;
        resolve(id,h->sign);
        return true;
    }
    unsigned create(string k,unsigned parent) {
        unsigned id=nodes.size();
        Node &n=nodes.emplace_back();
        n.key=move(k);
        n.parent=parent;
        if(auto it=base.find(n.key);it!=base.end()) {
            const auto &h=it->second;
            if(h.sign) resolve(id,h.sign);
            else if(h.effort) n.estimate(h.pn,h.dn,h.effort);
        }
        return id;
    }
    void resolve(unsigned id,int sign) {
        Node &n=nodes[id];
        if(n.sign && n.sign!=sign) throw runtime_error("contradictory witness");
        if(n.sign) return;
        n.sign=sign;
        n.pn=sign==1 ? 0:infCost;
        n.dn=sign==1 ? infCost:0;
        if(!loading)changes.push_back(id);
        if(!loading && n.count && n.parent && nodes[n.parent].parent)
            composed.push_back(id);
    }
    void update(unsigned id) {
        auto &n=nodes[id];
        if(n.sign || !n.count) return;
        double best=infCost,total=0,largest=0;
        bool all=true,dead=true;
        for(unsigned j=n.first;j<n.first+n.count;++j) {
            const auto &c=nodes[j];
            if(c.sign<0) { resolve(id,1);return; }
            if(c.sign>0) continue;
            all=false;
            if(!c.blocked) dead=false;
            best=min(best,c.dn);
            total+=c.pn;
            largest=max(largest,c.pn);
        }
        if(all) { resolve(id,-1);return; }
        n.blocked=dead;
        n.pn=min(1e40,best+.02);
        double discount=mode==1 ? 1 : (mode==2 ? .35:.7);
        n.dn=min(1e40,largest+discount*(total-largest)+.02);
    }
    void bubble(unsigned id) {
        while(id){update(id); id=nodes[id].parent;}
    }
    // On path-dependent exclusions we cannot remove a legal AND child.
    // It remains an unknown obligation even when it is unschedulable.
    bool position(unsigned id,Start &s) {
        try {
            Replay replay{{},{}};
            s=follow(nodes[id].key,replay);
        } catch (const runtime_error& e) {
            string msg=e.what();
            if(msg!="prefix repetition" && msg!="prefix draw risk" && msg!="prefix too deep")throw;
            nodes[id].blocked=true; ++skips;return false;
        }
        return true;
    }
    void expand(unsigned id,unsigned depth=1) {
        auto &n=nodes[id];
        if(n.sign || n.count || n.blocked)return;
        Start s;
        if(!position(id,s))return;
        if(probe(id,s))return;
        bool opp=false;
        for(auto x:s.board.squares) if(x && color(x)!=s.board.side)opp=true;
        const auto list=legal(s.board);
        if(!opp || !list.count) {resolve(id,opp?1:-1);return;}
        if(n.key.size()>=maxBytes) {n.blocked=true;return;}
        if(nodes.size()+list.count>cap)return;
        n.first=nodes.size();
        n.count=list.count;
        for(int i=0;i<list.count;++i)create(n.key+Replay::uci(list.items[i]),id);
        update(id);
        if(depth>1 && !n.sign) {
            for(unsigned j=n.first;j<n.first+n.count;++j)expand(j,depth-1);
            update(id);
        }
    }
    void load() {
        if(auto file=getenv("LEDGER"))db=make_unique<ledger::Library>(file);
        base.reserve(1900000);
        ifstream signs("index"),hints("hints"),in("seed");
        string k; int sign;
        while(signs>>k>>sign) {
            if(abs(sign)!=1)throw runtime_error("bad hint sign");
            auto &prior=base[k];
            if(prior.sign && prior.sign!=sign)throw runtime_error("conflicting input");
            prior.sign=sign;
        }
        unsigned p,d,e;
        while(hints>>k>>p>>d>>e) {
            if(!p || !d) continue;
            auto &h=base[k];
            if(!h.sign && h.effort<e)h={0,p,d,e};
        }
        if(filesystem::exists("rolling")) {
            ifstream rolling("rolling");
            while(rolling>>k>>p>>d>>e){
                if(p && d && !base[k].sign)base[k]={0,p,d,e};
            }
            if(!rolling.eof())throw runtime_error("bad rolling frontier");
        }
        if(!signs.eof() || !hints.eof()) throw runtime_error("unreadable snapshot");
        set<string> seen;
        while(in>>k) {
            if(!seen.insert(k).second) throw runtime_error("duplicate root");
            unsigned id=create(k,0);
            roots.push_back(id);
            expand(id,warm);
        }
        if(roots.empty() || !in.eof()) throw runtime_error("bad seed");
        loading=false;
        cerr<<"loaded "<<base.size()<<" priors, "<<nodes.size()<<" active nodes\n";
    }
    // Turn alternates, so a proof for the mover needs a single losing
    // child. A disproof needs every child to have a winning strategy.
    unsigned descend(unsigned id,int want) {
        while(true) {
            Node &n=nodes[id];
            if(n.sign || n.blocked || n.sealed) return 0;
            if(!n.count) {
                if(!n.tested || n.key.size()>=maxBytes) return id;
                expand(id);
                bubble(id);
                if(n.sign || n.blocked || !n.count) return 0;
            }
            double best=infCost*10;
            unsigned choice=0;
            for(unsigned j=n.first;j<n.first+n.count;++j) {
                auto &c=nodes[j];
                if(c.sign || c.blocked || c.sealed)continue;
                // Prover minimizes the cost of a winning choice. On the
                // adversary's turn first challenge the plan with the most
                // dangerous reply, occasionally cash in an easy sibling.
                double cost;
                if(want>0) cost=log(c.dn+.001);
                else if((sequence+round)%5==0)cost=log(c.pn+.001);
                else cost=log(c.dn+.001)-.35*log(c.pn+.001);
                cost+=log1p(c.busy)*(want>0?.65:1.4);
                cost+=.075*log1p(c.visits);
                if(sequence%9==0) cost+=double(rng()%1000)/260.;
                if(cost<best) {best=cost;choice=j;}
            }
            if(!choice){n.sealed=true;sealed.push_back(id);return 0;}
            id=choice;want=-want;
        }
    }
    vector<unsigned> sealed;
    void reserve(unsigned id) {
        nodes[id].sealed=true;sealed.push_back(id);
        while(id) {
            auto &n=nodes[id]; ++n.busy; ++n.visits;
            id=n.parent;
        }
    }
    void unseal() {
        for(auto id:sealed) {
            nodes[id].sealed=false;
            while(id && nodes[id].busy) { nodes[id].busy=0;id=nodes[id].parent; }
        }
        sealed.clear();
    }
    void report(const Path &dir) {
        ofstream out(dir/"roots.tsv"),branches(dir/"replies.tsv"),delta(dir/"changes.tsv");
        auto emit=[&](ostream &o,unsigned id){
            auto &n=nodes[id];
            unsigned wins=0,losses=0;
            for(unsigned j=n.first;j<n.first+n.count;++j) {
                wins+=nodes[j].sign==1;losses+=nodes[j].sign==-1;
            }
            o<<n.key<<'\t'<<n.sign<<'\t'<<n.count<<'\t'<<wins<<'\t'<<losses<<'\t'
                <<n.pn<<'\t'<<n.dn<<'\t'<<n.visits<<'\n';
        };
        for(auto id:roots) {
            auto& n=nodes[id];emit(out,id);
            for(unsigned j=n.first;j<n.first+n.count;++j)emit(branches,j);
        }
        for(auto id:changes) {
            auto &n=nodes[id];
            delta<<n.key<<'\t'<<n.sign<<'\t'<<n.count<<'\n';
        }
        out.close();branches.close();delta.close();
        if(!out||!branches||!delta)throw runtime_error("cannot write metrics");
        if(db){
            ofstream counts(dir/"ledger.tsv");
            counts<<db->probes<<'\t'<<db->hits<<'\t'<<db->skipped<<'\t'<<db->inserted<<'\n';
        }
        changes.clear();
    }

    size_t plan(const Path &dir) {
        if(!pending.empty())throw runtime_error("unfinished batch");
        ofstream f(dir/"tasks.tsv");
        ++round;
        unsigned noWork=0;
        for(unsigned tries=0;pending.size()<batch && tries<50*batch && nodes.size()+256<cap;++tries){
            unsigned root=roots[(sequence++)%roots.size()];
            if(nodes[root].sealed || nodes[root].blocked || nodes[root].sign) {
                if(++noWork>=roots.size())break;
                continue;
            }
            noWork=0;
            int want=(sequence/roots.size()+round)%5==0 ? -1:1;
            auto id=descend(root,want);
            if(!id)continue;
            Node &n=nodes[id];
            Start s;
            if(!position(id,s)) {bubble(id);continue;}
            if(n.key.size()>=maxBytes && n.tested) {
                n.blocked=true; bubble(id); continue;
            }
            if(probe(id,s)) {bubble(id);continue;}
            auto notation=fen(s.board,s.clock,s.fullmove);
            reserve(id);
            auto [it,inserted]=fenToKey.try_emplace(ledger::identity(s.board),n.key);
            pending[it->second].push_back(id);
            if(inserted) {
                int relative=want;
                for(auto p=id;p!=root;p=nodes[p].parent)relative=-relative;
                notationOf[n.key]=move(notation);wants[n.key]=relative;
            }
        }
        for(auto &[k,group]:pending) {
            unsigned id=group.front(),parent=nodes[id].parent;
            const auto &n=nodes[parent];
            unsigned open=0;
            for(unsigned j=n.first;j<n.first+n.count;++j)open+=!nodes[j].sign;
            // Escalate where one proof could benefit several parents.
            double leverage=double(group.size())*(1.+3./max(1u,open));
            f<<k<<'\t'<<notationOf[k]<<'\t'<<wants[k]<<'\t'<<leverage;
            if(parent)f<<'\t'<<n.key;
            f<<'\n';
        }
        notationOf.clear();wants.clear();
        f.close();if(!f)throw runtime_error("cannot write tasks");
        unseal();fenToKey.clear();
        return pending.size();
    }

    void receive(const Path &dir) {
        ifstream f(dir/"gpu/scores.tsv"),proofs(dir/"gpu/proofs.tsv");
        ofstream extras(dir/"aliases.tsv");
        map<string,string> witness;
        string row,k;
        while(getline(proofs,row)) {
            auto t=row.find('\t');
            if(t==row.npos || !witness.emplace(row.substr(0,t),row.substr(t+1)).second)
                throw runtime_error("invalid proof row");
        }
        if(!proofs.eof())throw runtime_error("missing proof stream");
        if(db)db->begin();
        while(getline(f,row)) {
            unsigned p,d,e,slots;int sign;
            istringstream fields(row);
            if(!(fields>>k>>p>>d>>e>>sign>>slots) || !pending.contains(k) ||
               sign < -1 || sign > 1 || (sign!=0)!=witness.contains(k))
                throw runtime_error("unmatched result");
            for(auto id:pending.at(k)) {
                Node &n=nodes[id];
                if(sign) {
                    const auto &json=witness.at(k);
                    try {
                        Replay r{json,{}};
                        auto s=follow(n.key,r);
                        int value=r.check(s.board,s.clock)?1:-1;
                        if(value!=sign || !r.json.empty())throw runtime_error("bad certificate");
                        if(db && n.key==k)db->save(k,s.board,sign,r.nodes,json);
                    } catch(const runtime_error&) {
                        if(n.key==k)throw;
                        n.estimate(1,1,1);++skips;continue;
                    }
                    if(n.key!=k)extras<<n.key<<'\t'<<json<<'\n';
                    resolve(id,sign);
                } else {
                    n.estimate(max(1u,p),max(1u,d),e);
                }
                bubble(id);
            }
            pending.erase(k);
            witness.erase(k);
        }
        extras.close();
        if(!f.eof() || !pending.empty() || !witness.empty() || !extras)
            throw runtime_error("incomplete results");
        if(db)db->commit();
        report(dir);
    }

    // A separate program must verify every boundary proof, then assemble
    // all legal moves above it. No sign or estimate is sufficient on its own.
    void cut(unsigned id,ostream &out) {
        const Node &n=nodes[id];
        if(!n.sign)throw runtime_error("open witness");
        if(!n.count){out<<n.key<<'\t'<<n.sign<<'\n';return;}
        for(unsigned j=n.first;j<n.first+n.count;++j) {
            if(nodes[j].sign!=-n.sign)continue;
            cut(j,out);
            if(n.sign>0)break;
        }
    }
    void exportCuts(const Path &dir) {
        ofstream file(dir/"boundary.tsv"),claims(dir/"claims.tsv");
        auto requireCut=[&](unsigned id){
            claims<<nodes[id].key<<'\t'<<nodes[id].sign<<'\n';
            cut(id,file);
        };
        for(auto id:roots) {
            auto &n=nodes[id];
            if(n.sign)requireCut(id);
            else for(unsigned j=n.first;j<n.first+n.count;++j)
                if(nodes[j].sign && !base[nodes[j].key].sign)requireCut(j);
        }
        file.close();claims.close();
        if(!file || !claims)throw runtime_error("boundary write");
    }
    bool gather(unsigned id,vector<unsigned>& leaves,unsigned& work,unsigned limit) {
        if(!work || leaves.size()>=limit)return false;
        --work;
        const auto &n=nodes[id];
        if(!n.sign)throw runtime_error("open intermediate cut");
        if(!n.count){leaves.push_back(id);return true;}
        for(unsigned j=n.first;j<n.first+n.count;++j) {
            if(nodes[j].sign!=-n.sign) {
                if(n.sign<0)throw runtime_error("incomplete losing cut");
                continue;
            }
            if(!gather(j,leaves,work,limit))return false;
            if(n.sign>0)return true;
        }
        if(n.sign>0)throw runtime_error("missing winning move");
        return true;
    }
    void exportIntermediate() {
        ofstream out("intermediate.tsv");
        unsigned targets=config("CUT_TARGETS",64,512),remaining=config("CUT_LEAVES",256,4096);
        unsigned work=remaining*16;
        auto earlier=[&](unsigned a,unsigned b){
            auto la=nodes[a].key.size(),lb=nodes[b].key.size();
            return la==lb?a<b:la<lb;
        };
        // Limit sorting and avoid exporting partial AND obligations.
        size_t inspect=min(composed.size(),size_t(targets)*4);
        partial_sort(composed.begin(),composed.begin()+inspect,composed.end(),earlier);
        vector<unsigned> leaves;
        for(size_t i=0;i<inspect && targets && remaining && work;++i) {
            auto id=composed[i];
            leaves.clear();
            if(!gather(id,leaves,work,remaining))continue;
            for(auto leaf:leaves)
                out<<nodes[id].key<<'\t'<<nodes[id].sign<<'\t'
                   <<nodes[leaf].key<<'\t'<<nodes[leaf].sign<<'\n';
            remaining-=leaves.size();
            --targets;
        }
        out.close();if(!out)throw runtime_error("intermediate write");
    }
};
}
int main()try {
    Search tree;
    tree.load();
    tree.report(".");
    tree.exportCuts(".");
    std::cout<<"ready"<<std::endl;
    std::string command;
    Path dir;
    while(std::cin>>command>>dir) {
        if(command=="plan"){
            auto n=tree.plan(dir);
            if(!n) {tree.report(dir);tree.exportCuts(dir);}
            std::cout<<n<<std::endl;
        } else if(command=="apply"){
            tree.receive(dir);
            tree.exportCuts(dir);
            std::cout<<"ok "<<tree.nodes.size()<<" "<<tree.skips<<std::endl;
        } else throw std::runtime_error("unknown command");
    }
    if(!std::cin.eof())return 2;
    tree.exportIntermediate();
    return 0;
} catch(const std::exception& e) {
    std::cerr<<e.what()<<'\n';return 1;
}
