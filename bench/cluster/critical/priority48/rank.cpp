// Experimental replacement for the tactical candidate + tried pipeline.
// Schedules work only. The sign of a child is unknown until verified.
#define main rank_reference
#include "bench/c4gpu/early/rank.cpp"
#undef main
#include "bench/c4gpu/early/perflab/cascade.hpp"
#include "src/fen.hpp"

static int select_rows(int argc,char** argv){
    if(argc!=6)return 2;
    unsigned limit=num(argv[4]),reserve=num(argv[5]);
    if(!limit||reserve>limit)return 2;
    Cascade c;
    c.load(argv[1]);
    struct Group {unsigned degree=0; vector<View> lines;};
    unordered_map<View,Group> groups;
    View status=c.storage;
    while(!status.empty()){
        auto row=field(status,'\n');
        auto path=field(row,'\t');
        if(field(row,'\t')!="0")continue;
        field(row,'\t');
        auto degree=num(field(row,'\t'));
#ifdef FORCE_PARENTS
        if(degree==1)
#else
        if(degree>=2)
#endif
            groups[path].degree=degree;
    }
    string history=readAll(argv[3]),children=readAll(argv[2]);
    unordered_set<View> tried;
    View prev=history;
    while(!prev.empty())tried.insert(field(prev,'\n'));
    View rows=children;
    while(!rows.empty()){
        auto line=field(rows,'\n'),fen=line;
        auto path=field(fen,'\t');
        if(path.empty()||fen.empty())return 3;
        auto it=groups.find(Cascade::parent(path));
        if(it!=groups.end())it->second.lines.push_back(line);
    }
    using Entry=pair<double,View>;
    vector<Entry> full,partial;
    for(auto &[parent,g]:groups){
        if(g.lines.empty())continue;
        auto open=c.open.at(parent);
        if(g.lines.size()>open||open>g.degree)return 3;
        bool complete=g.lines.size()==open;
        if(!complete&&!reserve)continue;
        auto fen=g.lines.front();
        auto first=field(fen,'\t');
        bool black=fen.find(" b ")!=View::npos;
        double value=(1+2*c.depth(first,!black)+c.depth(first,black)+2./open)
                     /(1+0.018*first.size());
        for(auto line:g.lines){
            auto pos=line;
            auto path=field(pos,'\t');
            if(tried.contains(path))continue;
#ifdef FORCE_PARENTS
            // Pick the end of a forced run once. Both signs close a forced parent.
            if(path.size()>216 || !c.open.contains(path) || groups.contains(path))continue;
#endif
            auto p=anti::parse(string(pos));
            int drops=0;
            for(int i=0;i<10;i++){
                auto moves=anti::legal(p);
                if(moves.count!=1)break;
                auto m=moves.items[0];
                drops+=p.squares[m.to]!=0;
                p=anti::play(p,m);
            }
#ifdef DOUBLE_CAPTURE
            // Test short AND nodes. Both replies must be covered for a loss.
            if(drops || path.size()>216 || !c.open.contains(path))continue;
            auto options=anti::legal(p);
            if(options.count!=2 || !p.squares[options.items[0].to])continue;
#else
            if(!drops&&open>3)continue;
#endif
            int men=count_if(p.squares,p.squares+64,[](auto pc){return pc!=0;});
            // A partial group's only immediate closing sign is a mover loss.
            double benefit=complete?value:(1+2*c.depth(path,false))/(1+0.018*path.size());
#ifdef FORCE_PARENTS
            benefit=log1p(c.depth(path,true)+c.depth(path,false));
            if(getenv("WIDE_EXIT"))
                benefit+=0.25*anti::legal(p).count-0.15*path.size();
#endif
            double score=benefit+2*drops-0.65*men-0.06*path.size();
            (complete?full:partial).emplace_back(-score,line);
        }
    }
    sort(full.begin(),full.end());
    sort(partial.begin(),partial.end());
    unordered_set<View> parents,seen;
    unsigned n=0;
    auto emit=[&](const vector<Entry>& order,unsigned cap,bool diversify){
        for(auto [score,line]:order){
            if(n==cap)break;
            auto fen=line;
            auto parent=Cascade::parent(field(fen,'\t'));
            if(diversify&&parents.contains(parent))continue;
            if(!seen.insert(fen).second)continue;
            if(diversify)parents.insert(parent);
            cout<<line<<'\n';
            ++n;
        }
    };
#ifdef DOUBLE_CAPTURE
    emit(partial,limit,true);
#else
    emit(partial,reserve,true);
#endif
    auto rescued=n;
    emit(full,limit,false);
    cerr<<"selected "<<n<<" partial "<<rescued<<'\n';
    return n?0:4;
}
int main(int argc,char**argv){
    try{return select_rows(argc,argv);}
    catch(const exception& e){cerr<<e.what()<<'\n';return 2;}
}
