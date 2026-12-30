// Independent bitboard verification of every move in White's safety policy.
#define ANTICHESS_BITS_LIBRARY
#include "bench/deterministic/week/shortcut/bits.cpp"
#include <array>
namespace {
using Key=array<Bits,10>;
Key id(const Board& b){
    return {b.side[0],b.side[1],b.pieces[1],b.pieces[2],b.pieces[3],
            b.pieces[4],b.pieces[5],b.pieces[6],Bits(b.turn),Bits(b.ep+1)};
}
}
int main(int argc,char** argv)try{
    require(argc==2);
    Audit a{{},{}};
    auto start=a.start(argv[1]);
    vector<Board> order{start.board};
    set<Key> visited{id(start.board)};
    size_t choices=0,terminals=0,edges=0;
    for(size_t i=0;i<order.size();++i){
        Board board=order[i];
        if(!board.side[0]){
            require(board.side[1]);
            ++terminals;continue;
        }
        require(board.side[1]);
        MoveBuffer<MaxMoves> out;
        expand(board,tables,out);
        require(out.count>=0&&out.count<=MaxMoves);
        if(!out.count){
            require(!board.turn);
            ++terminals;continue;
        }
        vector<pair<string,Move>> list;
        for(int j=0;j<out.count;++j)list.emplace_back(uci(out.moves[j]),out.moves[j]);
        sort(list.begin(),list.end(),[](const auto& x,const auto& y){return x.first<y.first;});
        if(!board.turn){
            unsigned char n=0;
            cin.read(reinterpret_cast<char*>(&n),1);
            require(cin.good()&&n<list.size());
            list={list[n]};++choices;
        }else edges+=list.size();
        for(auto [code,m]:list){
            Board next=board.after(m);
            if(visited.insert(id(next)).second)order.push_back(next);
        }
    }
    require(cin.peek()==EOF&&!cin.bad());
    cout<<"states "<<order.size()<<" choices "<<choices<<" black_moves "<<edges<<" terminals "<<terminals<<'\n';
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
