// Compile partial strategies into complete sets of legal obligations.
// A route prescribes one move for the proposed winner. Every move by
// the other side is generated here, including unlisted siblings.
#define ANTICHESS_COMBINE_LIBRARY
#include "../../combine/combine.cpp"
#include "../book.hpp"
using namespace std;

namespace {
struct Route {
    string root, side;
    map<string,int> tips;
    map<string,set<string>> paths;
    bool own(const string& k) const {
        Replay r{{},{}};
        return bool(follow(k,r).board.side)==(side=="black");
    }
    void add(string k,int rank) {
        if(rank<0 || rank>3 || k==root || !k.starts_with(root) || !own(k) ||
           !tips.emplace(k,rank).second)throw runtime_error("bad route endpoint "+k);
        while(k.size()>root.size()){
            string parent=k.substr(0,k.size()-(k.back()>='1' && k.back()<='8'?4:5));
            paths[parent].insert(k);
            k=parent;
        }
        if(k!=root)throw runtime_error("misaligned ancestor");
    }
    void complete(){
        for(auto &[k,children]:paths){
            if(tips.contains(k))throw runtime_error("nested endpoint");
            if(own(k)){
                if(children.size()!=1)throw runtime_error("two proposed moves "+k);
            }else{
                Replay r{{},{}};
                auto moves=legal(follow(k,r).board);
                for(int i=0;i<moves.count;++i)
                    children.insert(k+Replay::uci(moves.items[i]));
                if(children.size()!=size_t(moves.count))throw runtime_error("bad sibling");
            }
        }
    }
};
struct Run {
    ledger::Library db;
    Store store;
    ofstream newProof{"new.tsv"},todo{"tasks.tsv"},state{"routes.tsv"},
             audit{"progress.tsv"},sync{"sync.keys"}, replies{"choices.tsv"};
    int sign(const string& k)const {
        auto it=store.find(k);
        return it==store.end()?0:(it->second.win?1:-1);
    }
    // Work backwards, retaining the exact prefix even for a transposition.
    void close(const string &k) {
        if(store.contains(k))return;
        Replay r{{},{}};
        auto pos=follow(k,r);
        if(auto w=db.find(k,pos.board)){
            retain(store,k,{w->sign==1,w->nodes,move(w->json)});
        }else if(auto p=compose(k,store)){
            newProof<<k<<'\t'<<p->json<<'\n';
            retain(store,k,move(*p));
        }
    }
    // Measure the alternatives that are still available to the proposed
    // winner. Follow forced plies before taking the first real decision.
    // Never drop a legal move on a repetition or clock boundary.
    void inspect(const string& name,const string &key, unsigned depth=0) {
        Replay history{{},{}};
        auto pos=follow(key,history);
        auto moves=legal(pos.board);
        if(sign(key))return;
        for(int j=0;j<moves.count;++j){
            auto child=key+Replay::uci(moves.items[j]);
            Replay r{{},{}};
            try { (void)follow(child,r); }
            catch(const runtime_error &e){
                string msg=e.what();
                if(msg!="prefix repetition" && msg!="prefix draw risk" &&
                   msg!="prefix too deep")throw;
                replies<<name<<'\t'<<key<<'\t'<<child<<"\t0\t0\tdeferred\n";
                continue;
            }
            if(moves.count==1 && depth<12)inspect(name,child,depth+1);
            close(child);
            replies<<name<<'\t'<<key<<'\t'<<child<<'\t'<<sign(child)<<'\t'
                   <<(sign(child)?store.at(child).nodes:0)<<"\tlegal\n";
        }
        close(key);
    }
    struct Result {
        bool blocked=false;
        size_t covered=0;
        vector<pair<string,int>> jobs;
    };
    void visit(const Route& route,const string& k,Result& result) {
        if(sign(k)){
            if(sign(k)!=(route.own(k)?1:-1))result.blocked=true;
            else ++result.covered;
        }else if(auto it=route.paths.find(k);it!=route.paths.end()){
            for(const auto& c:it->second)visit(route,c,result);
        }else if(auto t=route.tips.find(k);t!=route.tips.end()){
            result.jobs.emplace_back(k,t->second);
        }else throw runtime_error("missing supporting proof "+k);
    }
    void evaluate(const string& name,Route& r) {
        r.complete();
        set<string> keys{r.root};
        for(const auto& [parent,children]:r.paths)
            keys.insert(children.begin(),children.end());
        for(auto& [k,rank]:r.tips)inspect(name,k);
        for(auto it=keys.rbegin();it!=keys.rend();++it)close(*it);
        Result result;
        visit(r,r.root,result);
        if(!result.blocked && !sign(r.root) && result.jobs.empty())
            throw runtime_error("failed to reconstruct closed route");
        const char* verdict=result.blocked?"failed":sign(r.root)?"closed":"open";
        set<string> boards;
        if(!result.blocked)for(auto& [k,rank]:result.jobs){
            Replay hist{{},{}};
            auto board=ledger::identity(follow(k,hist).board);
            if(boards.insert(board).second)
                todo<<rank<<'\t'<<k<<'\t'<<r.side<<'\t'<<name<<'\t'<<result.jobs.size()<<'\n';
        }
        for(auto &k:keys){
            audit<<name<<'\t'<<k<<'\t'<<sign(k)<<'\t'
                 <<(sign(k)?store.at(k).nodes:0)<<'\n';
            // Share deep endpoints, even if an earlier move later supersedes them.
            if(r.tips.contains(k)||k==r.root)sync<<k<<'\n';
        }
        state<<name<<'\t'<<r.root<<'\t'<<verdict<<'\t'<<sign(r.root)<<'\t'
             <<result.covered<<'\t'<<result.jobs.size()<<'\t'<<boards.size()<<'\n';
    }
};
}
int main(int argc,char**argv) try {
    if(argc!=2)throw runtime_error("usage: routes DB < catalog");
    map<string,Route> routes;
    string line;
    while(getline(cin,line)){
        string name,side,root,k,extra;
        istringstream in(line);
        int rank;
        if(!(in>>name>>side>>root>>rank>>k) || in>>extra ||
            (side!="black" && side!="white"))throw runtime_error("bad catalog");
        auto& r=routes[name];
        if(!r.root.empty() && (r.root!=root || r.side!=side))
            throw runtime_error("inconsistent strategy");
        r.root=root;r.side=side;r.add(k,rank);
    }
    if(!cin.eof()||routes.empty())throw runtime_error("missing catalog");
    Run run{ledger::Library(argv[1])};
    // Close inner plans first, so their result can immediately propagate
    // through every enclosing strategy in this pass.
    vector<string> order;
    for(auto& [name,r]:routes)order.push_back(name);
    stable_sort(order.begin(),order.end(),[&](auto& a,auto& b){
        return routes.at(a).root.size()>routes.at(b).root.size();
    });
    for(auto& name:order)run.evaluate(name,routes.at(name));
    for(auto f:{&run.newProof,&run.todo,&run.state,&run.audit,&run.sync,&run.replies}){
        f->close();if(!*f)throw runtime_error("write failure");
    }
}catch(const exception& e){cerr<<e.what()<<'\n';return 2;}
