// Recover White's moves by placement from overlapping partial histories.
// Emit every path, including transpositions, until the first six-man board.
#define ANTICHESS_BITS_LIBRARY
#include "bench/deterministic/week/shortcut/bits.cpp"
#include "bench/deterministic/week/bridge/wdl_filter.hpp"
#include <map>
#include <array>
namespace {
using Key=array<Bits,10>;
Key id(const Board& b){
    return {b.side[0],b.side[1],b.pieces[1],b.pieces[2],b.pieces[3],
            b.pieces[4],b.pieces[5],b.pieces[6],Bits(b.turn),Bits(b.ep+1)};
}
map<Key,string> book;
size_t paths=0,edges=0,decisions=0,black=0,white=0,lmax=0;
set<Key> all;
void offer(State s,string_view suffix){
    while(!suffix.empty()){
        require(popcount(s.board.side[0]|s.board.side[1])>6);
        auto m=s.moves();
        auto i=find_if(m.begin(),m.end(),[&](Move a){return suffix.starts_with(uci(a));});
        require(i!=m.end());
        if(!s.board.turn)book.try_emplace(id(s.board),uci(*i));
        suffix.remove_prefix(uci(*i).size());
        s=s.after(*i);
    }
    require(popcount(s.board.side[0]|s.board.side[1])==6&&!s.quiet);
}
void emit(Audit& a,State s,const string& path,size_t depth){
    auto& b=s.board;
    all.insert(id(b));++paths;
    if(popcount(b.side[0]|b.side[1])==6){
        require(!s.quiet);
        require(wdl_filter::query(b)==(b.turn?-1:1));
        (b.turn?black:white)++;
        lmax=max(lmax,depth);
        cout<<path<<'\n';return;
    }
    a.push(s);
    auto moves=s.moves();require(!moves.empty());
    if(!b.turn){
        if(!book.contains(id(b)))throw runtime_error("no White move for "+path);
        auto code=book.at(id(b));++decisions;
        auto i=find_if(moves.begin(),moves.end(),[&](Move q){return uci(q)==code;});
        require(i!=moves.end());
        emit(a,s.after(*i),path+code,depth+1);
    }else{
        sort(moves.begin(),moves.end(),[](Move x,Move y){return uci(x)<uci(y);});
        edges+=moves.size();
        for(auto m:moves)emit(a,s.after(m),path+uci(m),depth+1);
    }
    a.path.pop_back();
}
}
int main(int argc,char** argv)try{
    if(argc==3 && string(argv[1])=="--moves"){
        auto root=Audit{{},{}}.start(argv[2]);
        for(auto m:root.moves())cout<<argv[2]<<uci(m)<<'\n';
        return !cout;
    }
    require(argc==2&&getenv("WDL")&&load_tables());
    Audit a{{},{}};auto root=a.start(argv[1]);
    for(string line;cin>>line;){
        require(line.starts_with(argv[1]));
        offer(root,string_view(line).substr(strlen(argv[1])));
    }
    require(cin.eof()&&!cin.bad());
    emit(a,root,argv[1],0);
    cerr<<"paths "<<paths<<" unique "<<all.size()<<" decisions "<<decisions<<" black_edges "<<edges<<" black_exits "<<black<<" white_exits "<<white<<" max_plies "<<lmax<<'\n';
    return !cout;
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
