// Optional proposal generator. A table value is only a hint. Neither
// verifier links this program or reads table files.
#define ANTICHESS_BITS_LIBRARY
#include "bench/deterministic/week/shortcut/bits.cpp"
#include "bench/deterministic/week/bridge/wdl_filter.hpp"
#include <array>
using namespace std;
using namespace anti;
namespace {
using Key=array<Bits,10>;
Key identify(const Board& b){
    return {b.side[0],b.side[1],b.pieces[1],b.pieces[2],b.pieces[3],
            b.pieces[4],b.pieces[5],b.pieces[6],Bits(b.turn),Bits(b.ep+1)};
}
struct Propose {
    vector<Board> pending;
    set<Key> reached;
    size_t choices=0;
    void push(Board b){
        if(reached.insert(identify(b)).second)pending.push_back(b);
        if(pending.size()>200000)throw runtime_error("proposal budget");
    }
    static vector<Move> moves(const Board& b){
        MoveBuffer<MaxMoves> v;
        expand(b,tables,v);
        require(v.count>=0&&v.count<=MaxMoves);
        vector<Move> result(v.moves,v.moves+v.count);
        sort(result.begin(),result.end(),[](Move m,Move n){return uci(m)<uci(n);});
        return result;
    }
    static int outcome(const Board& b){
        if(!b.side[0])return 1;
        if(!b.side[1])return -1;
        MoveBuffer<MaxMoves> v;
        expand(b,tables,v);
        if(!v.count)return b.turn?-1:1;
        return 0;
    }
    static bool candidate(const Board& b,int depth){
        int t=outcome(b);
        if(t)return t>0;
        int x=wdl_filter::query(b);
        if(x)return x==2||x==(b.turn?-1:1);
        // A file missing after a promotion can sometimes be bypassed
        // by a short search reaching a known class again.
        if(depth==0)return false;
        for(auto m:moves(b))
            if(candidate(b.after(m),depth-1)==!b.turn)return !b.turn;
        return b.turn;
    }
    void visit(const Board& b){
        int t=outcome(b);
        if(t<0)throw runtime_error("losing proposal");
        if(t)return;
        auto list=moves(b);
        if(b.turn){
            for(auto m:list)push(b.after(m));
            return;
        }
        vector<pair<int,int>> scores;
        for(int i=0;i<int(list.size());++i){
            Move m=list[i];
            Board q=b.after(m);
            int result=outcome(q);
            if(result<0)continue;
            int score=result?100000:reached.contains(identify(q))?10000:0;
            if(!score){
                MoveBuffer<MaxMoves> v;
                expand(q,tables,v);
                bool capture=q.side[0]&bit(v.moves[0].to);
                int distance=abs(2*(m.to%8)-7)+abs(2*(m.to/8)-7);
                score=(capture?500:0)-12*v.count-2*distance;
                if(v.count<=4)
                    for(int j=0;j<v.count;++j)
                        if(reached.contains(identify(q.after(v.moves[j]))))score+=100;
            }
            scores.emplace_back(-score,i);
        }
        sort(scores.begin(),scores.end());
        for(int d:{0,1,3,5})for(auto [negative,index]:scores){
            auto q=b.after(list[index]);
            if(!reached.contains(identify(q))&&!candidate(q,d))continue;
            cout.put(char(index));
            ++choices;
            push(q);
            return;
        }
        throw runtime_error("no candidate");
    }
    void run(Board root){
        push(root);
        for(size_t i=0;i<pending.size();++i){
            Board current=pending[i];
            visit(current);
        }
        cerr<<pending.size()<<" states "<<choices<<" choices "
            <<wdl_filter::probes<<" probes\n";
    }
};
}
int main(int argc,char** argv)try{
    if(argc!=2||!getenv("WDL")||!load_tables())throw runtime_error("usage: WDL=directory guide KEY");
    Audit a{{},{}};
    auto pos=a.start(argv[1]);
    require(popcount(pos.board.side[0]|pos.board.side[1])<=6);
    Propose p;
    p.run(pos.board);
    return !cout.flush();
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
