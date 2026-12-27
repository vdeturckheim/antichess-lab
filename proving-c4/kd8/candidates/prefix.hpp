#pragma once
#define main replay_main
#include "tests/replay.cpp"
#undef main
#include <map>
#include <set>
using namespace std;
struct Prefix {
    Position board;
    int clock=0;
    vector<Position> path;
    Prefix next(string move) const {
        auto list=legal(board);
        for(int i=0;i<list.count;i++){
            auto m=list.items[i];
            if(Replay::uci(m)!=move)continue;
            auto result=*this;
            result.path.push_back(board);
            result.clock=kind(board.squares[m.from])==Pawn||board.squares[m.to]?0:clock+1;
            result.board=play(board,m);
            return result;
        }
        throw runtime_error(move);
    }
};
inline Prefix afterKd8(){
    Prefix root{parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1")};
    istringstream line("c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5d2 e1d2 g8e7 "
                       "c2c7 b8d7 c7a7 a8a7 b2b4 a7a2 a1a2 c8a6 b5a6 e8d8");
    string key;
    while(line>>key)root=root.next(key);
    return root;
}
