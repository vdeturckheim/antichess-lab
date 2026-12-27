// Replay from the initial board. A Black win needs one certified response.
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
int main(){
    Prefix root{parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1")};
    istringstream line("c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5d2 e1d2 g8e7 "
                       "c2c7 b8d7 c7a7 a8a7 b2b4 a7a2 a1a2 c8a6 b5a6 e8d8");
    string key,json;
    while(line>>key)root=root.next(key);
    map<string,map<string,bool>> outcomes;
    size_t nodes=0;
    while(getline(cin,key,'\t')){
        if(!getline(cin,json)||key.size()!=13||!key.starts_with("xe8d8"))return 1;
        string white=key.substr(5,4),black=key.substr(9);
        auto p=root.next(white).next(black);
        Replay replay{json};
        replay.path=p.path;
        bool win=replay.check(p.board,p.clock);
        if(!replay.json.empty()||!outcomes[white].emplace(black,win).second)return 2;
        nodes+=replay.nodes;
    }
    auto moves=legal(root.board);
    cout<<"white,white_wins,white_losses,unknown,black_witness\n";
    int losses=0;
    for(int i=0;i<moves.count;i++){
        auto white=Replay::uci(moves.items[i]);
        int count=legal(root.next(white).board).count;
        int wins=0;
        string witness;
        for(auto &[reply,win]:outcomes[white]){
            wins+=win;
            if(!win&&witness.empty())witness=reply;
        }
        losses+=!witness.empty();
        cout<<white<<','<<wins<<','<<outcomes[white].size()-wins<<','
            <<count-outcomes[white].size()<<','<<witness<<'\n';
    }
    cerr<<nodes<<" nodes, "<<losses<<" refutations\n";
}
