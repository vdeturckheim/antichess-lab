// Compare two partial antichess strategies at the same position.
// Keep the complete move history. Neither equality of boards nor a search
// score settles a child. The shell driver replays every exported strategy.
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#include <fstream>
#include <map>
#include <set>
#include <filesystem>
using namespace std;
namespace {
const string root="xc2c4b8c6d2d4c6d4d1d4g7g5c1g5";
const string A=root+"a7a6d4d7e8d7g5e7g8e7", B=root+"a7a6g5e7g8e7d4d7e8d7";
void expect(bool ok,const string& what) { if(!ok) throw runtime_error(what); }
struct Node {
    string key,proof;
    bool gap=false;
    unsigned tried=0;
    map<string,Node*> children;
};
map<string,Node> graph;
Node& get(const string& k) {
    auto [it,fresh]=graph.try_emplace(k);
    auto& n=it->second;
    if(fresh){
        n.key=k;
        expect(k.starts_with(root),"outside 4.Bxg5");
        if(k!=root) {
            auto len=(k.back()>='1'&&k.back()<='8')?4u:5u;
            expect(k.size()>=root.size()+len,"truncated key");
            auto prefix=k.substr(0,k.size()-len);
            get(prefix).children.emplace(k.substr(prefix.size()),&n);
        }
    }
    return n;
}
void load(string dir){
    for(auto file:{"support.tsv","gaps"}){
        ifstream f(dir+"/"+file);string line;
        while(getline(f,line)){
            auto t=line.find('\t');
            auto& n=get(line.substr(0,t));
            expect(n.proof.empty()&&!n.gap,"duplicate leaf");
            if(string_view(file)=="gaps"){
                expect(t==string::npos,"malformed gap");
                n.gap=true;
            }else{
                expect(t!=string::npos && t+1<line.size(),"malformed witness");
                n.proof=line.substr(t+1);
            }
        }
        expect(f.eof()&&!f.bad(),"cannot read cut");
    }
    ifstream paths(dir+"/paths");string k;unsigned tried;
    set<string> loaded;
    while(paths>>k>>tried){
        expect(loaded.insert(k).second,"duplicate journal key");
        graph.at(k).tried=tried;
    }
    expect(paths.eof()&&!paths.bad()&&loaded.size()==graph.size(),"incomplete journal");
    for(auto& [key,n]:graph) {
        Replay h{{},{}};
        auto p=follow(key,h);
        expect(n.children.empty()==(n.gap||!n.proof.empty()),"missing or overlapping leaf");
        if(!n.proof.empty())expect(p.board.side==1,"expected Black-to-move sibling");
        if(n.children.empty())continue;
        auto moves=legal(p.board);
        set<string> all;
        for(int i=0;i<moves.count;++i)all.insert(Replay::uci(moves.items[i]));
        for(const auto& [m,_]:n.children)expect(all.contains(m),"illegal edge");
        expect(n.children.size()==(p.board.side?1:all.size()),"incomplete strategy at "+key);
    }
    expect(graph.contains(A)&&graph.contains(B),"both routes required");
}
struct Plan{
    const Node *source;
    map<string,Plan> next;
    size_t pending;
};
Plan copyPlan(const Node& n){
    Plan p{&n,{},size_t(n.gap)};
    for(const auto& [m,q]:n.children){
        auto a=copyPlan(*q);
        p.pending+=a.pending;
        p.next.emplace(m,std::move(a));
    }
    return p;
}
// The roots are both White to move. For matching Black moves we can keep
// comparing below them. If they differ, keep the smaller unresolved cut.
// Never replace a partial strategy by a single shallow unresolved node.
Plan splice(const Node& a,const Node& b,bool white) {
    if(!a.proof.empty())return copyPlan(a);
    if(!b.proof.empty())return copyPlan(b);
    if(a.gap)return copyPlan(b);
    if(b.gap)return copyPlan(a);
    if(!white&&a.children.begin()->first!=b.children.begin()->first){
        auto x=copyPlan(a),y=copyPlan(b);
        if(x.pending<y.pending)return x;
        return y;
    }
    expect(a.children.size()==b.children.size(),"disagree on legal replies");
    Plan p{&a,{},0};
    for(const auto& [m,q]:a.children){
        auto child=splice(*q,*b.children.at(m),!white);
        p.pending+=child.pending;
        p.next.emplace(m,std::move(child));
    }
    return p;
}
struct Archive {
    ofstream support,paths,gaps;
    size_t na=0,nb=0,other=0;
    explicit Archive(const string& dir) {
        expect(filesystem::create_directory(dir),"need fresh output");
        support.open(dir+"/support.tsv");paths.open(dir+"/paths");gaps.open(dir+"/gaps");
    }
    void emit(const Plan& p,const string& k) {
        auto pos=graph.find(k);
        unsigned tries=p.source->tried;
        if(pos!=graph.end())tries=max(tries,pos->second.tried);
        paths<<k<<'\t'<<tries<<'\n';
        if(p.source->gap){
            gaps<<k<<'\n';
            if(k.starts_with(A))++na;
            else if(k.starts_with(B))++nb;
            else ++other;
        }else if(!p.source->proof.empty())support<<k<<'\t'<<p.source->proof<<'\n';
        else for(const auto& [m,q]:p.next)emit(q,k+m);
    }
    void save(const string& mode) {
        support.close();gaps.close();paths.close();
        expect(support&&gaps&&paths,"write error");
        cout<<mode<<'\t'<<na<<'\t'<<nb<<'\t'<<other<<'\t'<<na+nb+other<<'\n';
    }
};
}
int main(int argc,char** argv)try{
    if(argc!=3)throw runtime_error("usage: weave INPUT OUTPUT");
    load(argv[1]);
    auto& a=graph.at(A);auto& b=graph.at(B);
    cout<<"mode\tqueen_first\tbishop_first\tother\thistories\n";
    for(string mode:{"baseline","queen","bishop","mixed"}){
        auto tree=copyPlan(graph.at(root));
        if(mode!="baseline"){
            auto p=mode=="mixed"?splice(a,b,true):copyPlan(mode=="queen"?a:b);
            auto& after=tree.next.at("a7a6");
            after.next.at("d4d7").next.at("e8d7").next.at("g5e7").next.at("g8e7")=p;
            after.next.at("g5e7").next.at("g8e7").next.at("d4d7").next.at("e8d7")=std::move(p);
        }
        string dir=string(argv[2])+"/"+mode;
        Archive out(dir);
        out.emit(tree,root);
        out.save(mode);
    }
    expect(bool(cout.flush()),"report write error");
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
