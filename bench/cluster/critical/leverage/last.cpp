// Advisory only. Find the remaining *registered* open child by FEN,
// including transpositions where its registered key has a different parent.
#define main expand_main
#include "bench/frontier/expand.cpp"
#undef main
#include <algorithm>
#include <charconv>
#include <fstream>
#include <unordered_map>
#include <unordered_set>
using namespace std;
using V=string_view;
static string load(const char *path){
    ifstream in(path,ios::ate|ios::binary);
    if(!in)throw runtime_error("input unavailable");
    string s(in.tellg(),'\0');
    in.seekg(0);
    if(!in.read(s.data(),s.size()))throw runtime_error("input truncated");
    return s;
}
static V field(V& row,char c='\t'){
    size_t end=row.find(c);
    if(end==V::npos)throw runtime_error("incomplete row");
    V part=row.substr(0,end);row.remove_prefix(end+1);return part;
}
static int number(V v){
    int n;
    auto [p,e]=from_chars(v.data(),v.data()+v.size(),n);
    if(e!=errc{}||p!=v.data()+v.size())throw runtime_error("bad number");
    return n;
}
struct State {
    V key;
    int open,degree;
    bool active=false;
};
struct Target {
    int count=0,above=0;
    size_t depth=999;
    V closest;
    vector<V> parents;
};
// Attribute matching graph signs only. Concurrent searches may have
// independently closed the same parent, so this is not a causal metric.
static int audit(const char* status,const char* report,const char* accepted){
    unordered_map<string,int> allow;
    if(accepted){
        ifstream in(accepted);string line;
        while(getline(in,line)){
            V row=line,key=field(row,','),label=field(row,',');
            if(label!="win"&&label!="loss")throw runtime_error("bad accepted.csv");
            allow[string(key)]=label=="win"?1:-1;
        }
        if(!in.eof())throw runtime_error("bad accepted.csv");
    }
    struct Candidate {string fen;int sign=0;};
    unordered_map<V,Candidate> children;
    unordered_map<V,pair<V,int>> parents;
    const string text=load(report);
    V rows=text;
    while(!rows.empty()){
        V r=field(rows,'\n'),key=field(r),pos=field(r),p=field(r);
        if(accepted&&!allow.contains(string(key)))continue;
        children.emplace(key,Candidate{string(pos)});
        auto [it,fresh]=parents.emplace(p,pair{key,0});
        if(!fresh&&it->second.first!=key)throw runtime_error("conflicting parent");
    }
    ifstream in(status);string line;
    while(getline(in,line)){
        V r=line,k=field(r);
        if(auto it=parents.find(k);it!=parents.end()){
            V copy=r;it->second.second=number(field(copy));
        }
        if(auto child=children.find(k);child!=children.end()){
            int sign=number(field(r));for(int i=0;i<4;i++)field(r);
            if(r!=child->second.fen)throw runtime_error("FEN mismatch");
            if(!accepted||allow.at(string(k))==sign)child->second.sign=sign;
        }
    }
    if(!in.eof())throw runtime_error("bad status");
    int resolved=0,observed=0,matched=0;
    for(const auto& [k,c]:children)resolved+=c.sign!=0;
    for(const auto& [p,edge]:parents){
        observed+=edge.second!=0;
        matched+=edge.second!=0&&edge.second==-children.at(edge.first).sign;
    }
    cout<<"targets "<<children.size()<<" resolved "<<resolved<<" parents "<<parents.size()
        <<" closed "<<observed<<" consistent "<<matched<<'\n';
    return 0;
}

int main(int argc,char **argv)try{
    if((argc==4||argc==5)&&V(argv[1])=="--audit")
        return audit(argv[2],argv[3],argc==5?argv[4]:nullptr);
    if(argc!=6)throw runtime_error("last status.tsv todo.tsv tried cap reserve");
    int cap=number(argv[4]);
    if(cap<=0)throw runtime_error("bad cap");
    // Match the registered queue's CLI. The reserve argument is unused.
    const string status=load(argv[1]),todo=load(argv[2]),tried=load(argv[3]);
    unordered_map<V,State> table;
    table.reserve(todo.size()/95);
    unordered_set<V> seen;
    V rows=tried;
    while(!rows.empty())seen.insert(field(rows,'\n'));
    rows=status;
    int all=0,aliases=0;
    while(!rows.empty()){
        V r=field(rows,'\n'),k=field(r);
        if(field(r)!="0")continue;
        int open=number(field(r)),degree=number(field(r));
        field(r);field(r);
        if(r.empty()||k.empty())throw runtime_error("bad status");
        auto [it,fresh]=table.emplace(r,State{k,open,degree});
        if(!fresh){
            ++aliases;
            if(k<it->second.key)it->second.key=k;
        }
        ++all;
    }
    // The todo list visits each unresolved exact FEN once in depth-first order.
    // Derive both possible propagation depths along the visited path.
    struct Entry {V path,pos; int open,win,loss;};
    vector<Entry> stack,near;
    rows=todo;
    int active=0,skipped=0;
    while(!rows.empty()){
        V pos=field(rows,'\n'),k=field(pos);
        auto it=table.find(pos);
        if(it==table.end()){++skipped;continue;}
        auto& st=it->second;
        st.active=true;++active;
        while(!stack.empty()&&!k.starts_with(stack.back().path))stack.pop_back();
        int win=0,loss=0;
        if(!stack.empty()){
            auto &p=stack.back();
            size_t n=k.size()-p.path.size();
            if(n==4||n==5){
                win=p.open==1?1+p.loss:0;
                loss=1+p.win;
            }
        }
        stack.push_back({k,pos,st.open,win,loss});
        if(st.open==1&&st.degree>1)near.push_back(stack.back());
    }
    unordered_map<V,Target> candidates;
    int found=0,alias=0,shallow=0;
    for(auto& e:near){
        string root(e.pos);
        auto p=parse(root);
        int clock,full;
        string ignore;
        if(!(istringstream(root)>>ignore>>ignore>>ignore>>ignore>>clock>>full))
            throw runtime_error("bad FEN");
        auto list=legal(p);
        if(list.count!=table.at(e.pos).degree)continue;
        int matches=0;
        V hit;
        bool different=false;
        for(int i=0;i<list.count;i++){
            auto m=list.items[i];
            int q=kind(p.squares[m.from])==Pawn||p.squares[m.to]?0:clock+1;
            auto it=table.find(fen(play(p,m),q,full+p.side));
            if(it==table.end()||!it->second.active)continue;
            hit=it->first;
            different=!it->second.key.starts_with(e.path);
            ++matches;
        }
        if(matches!=1)continue;
        ++found;alias+=different;shallow+=e.path.size()<=37;
        auto& t=candidates[hit];++t.count;
        V parent=table.at(e.pos).key;
        t.parents.push_back(parent);
        t.above=max(t.above,max(e.loss,e.win));
        if(e.path.size()<t.depth){t.depth=e.path.size();t.closest=parent;}
    }
    vector<pair<int,V>> order;
    int shared=0,previous=0;
    for(auto& [pos,t]:candidates){
        V key=table.at(pos).key;
        if(key.size()>216)continue;
        shared+=t.count>1;
        if(seen.contains(key)){++previous;continue;}
        // Weight reach first, then simultaneous parent count and depth.
        int priority=int(t.depth)-8*t.above-16*(t.count-1);
        if(getenv("LEVERAGE_SHALLOW"))
            priority=100*(int(t.depth)-4*t.above)-min(90,5*(t.count-1));
        order.emplace_back(priority,pos);
    }
    sort(order.begin(),order.end());
    cerr<<"open "<<all<<" aliases "<<aliases<<" active "<<active<<" skipped "<<skipped
        <<" last "<<near.size()<<" registered "<<found<<" moved "<<alias<<" shallow "<<shallow
        <<" distinct "<<candidates.size()<<" shared "<<shared<<" tried "<<previous<<" fresh "<<order.size()<<'\n';
    ofstream edges;
    if(auto file=getenv("LEVERAGE_EDGES")){
        edges.exceptions(ios::failbit|ios::badbit);
        edges.open(file);
    }
    int n=0;
    for(auto [cost,pos]:order){
        if(n==cap)break;
        auto& t=candidates.at(pos);
        if(edges.is_open())for(auto parent:t.parents)
            edges<<table.at(pos).key<<'\t'<<pos<<'\t'<<parent<<'\t'<<t.count<<'\t'<<t.above<<'\n';
        cout<<table.at(pos).key<<'\t'<<pos;
        if(getenv("LEVERAGE_REPORT"))cout<<'\t'<<t.closest<<'\t'<<t.count<<'\t'<<t.above;
        cout<<'\n';++n;
    }
    if(edges.is_open())edges.close();
    return n?0:4;
}catch(const exception& e){cerr<<e.what()<<'\n';return 2;}
