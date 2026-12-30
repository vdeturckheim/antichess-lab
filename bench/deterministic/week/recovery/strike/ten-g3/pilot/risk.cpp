// Inspect a saved proposal, never emit a proof. Use the same state
// identities and legal traversal as finish-small, without any table probes.
#define PILOT_FINISH_LIBRARY
#include "finish.cpp"

namespace {
struct Inspect {
    Search& s;
    GuideMap<bool> visited;
    size_t records=0,limit;
    int score(const Board& b) {
        auto it=s.marked.find(identify(b));
        require(it!=s.marked.end() && it->second);
        return int(it->second)-1;
    }
    void walk(const Board& b,const string& key,unsigned depth=0) {
        require(depth<=512);
        auto id=identify(b);
        int metric=score(b);
        if(!(metric&256) || !visited.emplace(id,true).second)return;
        if(++records>limit)throw runtime_error("report limit exceeded");
        MoveBuffer<MaxMoves> list;
        expand(b,tables,list);
        int n=list.count;
        auto own=s.prescribed.find(id);
        bool choice=b.turn==s.side;
        if(choice) {
            list.count=0;
            if(own!=s.prescribed.end())list.moves[list.count++]=own->second;
        }
        int bad=0;
        for(int i=0;i<list.count;++i)bad+=bool(score(b.after(list.moves[i]))&256);
        cout<<key<<'\t'<<int(b.turn)<<'\t'<<__builtin_popcountll(b.side[0]|b.side[1])
            <<'\t'<<(metric&255)<<'\t'<<n<<'\t'<<bad<<'\t'
            <<(s.anchor.find(id)!=s.anchor.end()?"fixed":choice?"choice":"all")<<'\t'
            <<(choice&&list.count?uci(list.moves[0]):"-")<<'\n';
        for(int i=0;i<list.count;++i) {
            auto m=list.moves[i];
            walk(b.after(m),key+uci(m),depth+1);
        }
    }
};
}
int main(int argc,char**argv)try{
    if(argc!=6)throw runtime_error("usage: risk KEY PLAN STREAM QUIET_LIMIT ROW_LIMIT");
    require(!getenv("PILOT_MERGE") && !setenv("PILOT_GRAFT",argv[4],1));
    Audit a{{},{}};
    auto root=a.start(argv[1]);
    Search s;
    s.side=pilotSide();
    require(root.board.turn==pilotTurn(s.side));
    s.graftLimit=number(argv[4],1,99);
    prescribe(s,argv[1],root,argv[2]);
    ifstream in(argv[3]);
    require(in && in.peek()!=EOF);
    recover(s,root.board,in,false);
    require(in.peek()==EOF && !in.bad());
    Inspect report{s,{},0,number(argv[5],1,10000000)};
    report.walk(root.board,argv[1]);
    require(report.records==s.repairOrder.size() && bool(cout.flush()));
    cerr<<"records "<<report.records<<" states "<<s.marked.size()<<" max quiet "<<s.maxQuiet<<'\n';
    return 0;
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
