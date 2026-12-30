// Enumerate the siblings needed for each alternate White plan. Every
// move on the spine must be legal under both independent generators.
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#define ANTICHESS_BITS_LIBRARY
#include "../../shortcut/bits.cpp"
#include <map>
int main()try{
    string stem;
    require(bool(getline(cin,stem)) && stem.size()==129 && cin.peek()==EOF);
    const auto base=stem.substr(0,25);
    const auto pivot=stem.substr(0,89)+"g1f3g7g5f3g5h7h6g5f7e8f7";
    vector<string> paths;
    for(string king:{"d2c1","d2d1","d2e1"}){
        paths.push_back(pivot+king+"a5a4b2b3a4b3");
        paths.push_back(pivot+king+"a5a4b2b4a4b3");
        paths.push_back(pivot+"b2b4a5b4"+king+"b4b3");
    }
    paths.push_back(pivot+"b2b4a5b4d2c3b4c3");
    set<string> used;
    map<string,int> boards;
    for(const auto& path:paths){
        require(path.size()==129);
        set<string> frontier;
        for(size_t i=base.size();i<=path.size();i+=4){
            auto k=path.substr(0,i);
            Replay history{{},{}};
            Start s=follow(k,history);
            Audit bits{};
            State t=bits.start(k);
            bits.push(t);
            require(s.clock==t.quiet && s.board.side==t.board.turn);
            auto a=legal(s.board);
            set<string> ma,mb;
            for(int j=0;j<a.count;++j)ma.insert(Replay::uci(a.items[j]));
            for(auto m:t.moves())mb.insert(uci(m));
            require(!ma.empty() && ma==mb);
            if(i==path.size()){
                require(!s.board.side && s.clock==0);
                auto board=fen(s.board,s.clock,s.fullmove);
                ++boards[board];
                cout<<path<<'\t'<<board<<'\t'<<frontier.size()<<'\n';
                continue;
            }
            auto selected=path.substr(i,4);
            require(ma.count(selected));
            if(s.board.side)for(auto& m:ma)if(m!=selected){
                frontier.insert(k+m);
                used.insert(k+m);
            }
        }
    }
    require(boards.size()==4);
    int shared=0,sole=0;
    for(auto& [b,n]:boards){shared+=n==3;sole+=n==1;}
    require(shared==3 && sole==1);
    for(const auto& key:used)cerr<<key<<'\n';
    require(bool(cout.flush())&&bool(cerr.flush()));
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
