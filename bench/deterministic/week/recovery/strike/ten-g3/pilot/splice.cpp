// Rebuild a complete move stream after replacing a failed branch.
// No table calls, stored outcomes, or reuse of the original traversal order.
#define PILOT_FINISH_LIBRARY
#include "finish.cpp"
namespace {
struct Emit {
    Search& s;
    size_t moves=0;
    bool risk=false;
    int walk(const Board& b,unsigned depth=0){
        require(depth<=512);
        auto k=identify(b);
        auto [it,fresh]=s.marked.emplace(k,0);
        if(!fresh){require(it->second);return it->second-1;}
        MoveBuffer<MaxMoves> list;
        expand(b,tables,list);
        int quiet=0;
        if(list.count<=0)require((list.count==0)==(b.turn==s.side));
        else if(b.turn==s.side){
            // Both source readers checked the move on this exact board.
            auto pos=s.prescribed.find(k);
            require(pos!=s.prescribed.end());
            list.moves[0]=pos->second;list.count=1;
            ++moves;
            s.out<<uci(pos->second)<<'\n';
        }else{
            sort(list.moves,list.moves+list.count,[](Move x,Move y){return uci(x)<uci(y);});
        }
        for(int j=0;j<list.count;++j){
            auto m=list.moves[j];
            int q=walk(b.after(m),depth+1);
            bool reset=(b.pieces[Pawn]&bit(m.from))||(b.side[b.turn^1]&bit(m.to));
            quiet=max(quiet,reset?1:1+q);
        }
        risk|=quiet>99;
        s.marked.at(k)=quiet+1;
        return quiet;
    }
};
void readStream(Search& s,const Board& b,const char* file,bool replace){
    ifstream in(file);
    require(in && in.peek()!=EOF);
    recover(s,b,in,false,0,replace);
    require(in.peek()==EOF && !in.bad());
}
}
int main(int argc,char**argv)try{
    if(argc!=6)throw runtime_error("usage: splice KEY OLD_STREAM BRANCH_KEY BRANCH_STREAM NEW_DIR");
    string key=argv[1],branch=argv[3];
    require(branch.starts_with(key));
    Audit a{{},{}},a2{{},{}};
    auto root=a.start(key),cut=a2.start(branch);
    Search s;
    s.side=pilotSide();
    require(root.board.turn==pilotTurn(s.side));
    readStream(s,root.board,argv[2],false);
    require(s.marked.find(identify(cut.board))!=s.marked.end());
    auto old=s.marked.size();
    s.marked.clear();
    readStream(s,cut.board,argv[4],true);
    auto imported=s.marked.size();
    s.marked.clear();
    filesystem::path dir=argv[5];
    require(filesystem::create_directory(dir));
    s.out.open(dir/"partial");
    require(bool(s.out));
    Emit e{s};
    e.walk(root.board);
    s.out.close();
    require(bool(s.out));
    cout<<old<<'\t'<<imported<<'\t'<<s.marked.size()<<'\t'<<e.moves<<'\t'<<e.risk<<'\n';
    require(bool(cout.flush()));
    filesystem::rename(dir/"partial",dir/(e.risk?"unfinished":"1.dag"));
    return e.risk?3:0;
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
