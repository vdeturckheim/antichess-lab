// Extract a candidate policy only to the first capture.
// Passing the verifiers requires a full replay with no missing probes.
#define RUNUP_LIBRARY
#include "runup.cpp"
#include <deque>
#include <unordered_set>
namespace {
uint64_t describe(const Board& b){
    // Every seven-man state contains both fixed pawns. Include all six
    // pieces directly after the first capture.
    uint64_t v=1;
    bool seven=popcount(b.side[0]|b.side[1])==7;
    if(seven)require((b.pieces[Pawn]&b.side[0]&wp)!=0);
    for(int p=1;p<=6;++p)for(Bits x=b.pieces[p];x;x&=x-1){
        int i=low(x);
        if(seven&&i==28)continue;
        v=(v<<10)|(p<<7)|((b.side[1]&bit(i))?64:0)|i;
    }
    return (v<<2)|(2*seven)|b.turn;
}
struct Plan{
    unordered_set<uint64_t> seen;
    deque<Board> pending;
    size_t decisions=0,replies=0,draw=0,positive=0;
    bool possible(const Board& b){
        if(popcount(b.side[0]|b.side[1])==6){
            int val=wdl_filter::query(b);
            return val==2||val==(b.turn?1:-1);
        }
        if(b.pieces[Pawn]==pawns&&popcount(b.pieces[King])!=3)return dominated(b);
        return !favorable(b);
    }
    void push(const Board& b){
        if(seen.insert(describe(b)).second)pending.push_back(b);
        if(seen.size()>45000000)throw runtime_error("proposal limit");
    }
    void visit(const Board& b){
        if(popcount(b.side[0]|b.side[1])==6){
            int val=wdl_filter::query(b);
            if(val==2)++draw;
            else{require(val==(b.turn?1:-1));++positive;}
            return;
        }
        MoveBuffer<MaxMoves> ms;
        expand(b,tables,ms);
        if(!ms.count){require(b.turn);return;}
        sort(ms.moves,ms.moves+ms.count,[](Move a,Move z){return uci(a)<uci(z);});
        if(!b.turn){
            replies+=ms.count;
            for(int j=0;j<ms.count;++j)push(b.after(ms.moves[j]));
            return;
        }
        int best=-100000,jbest=-1;
        for(int j=0;j<ms.count;++j){
            auto m=ms.moves[j];auto q=b.after(m);
            if(!possible(q))continue;
            MoveBuffer<MaxMoves> v;expand(q,tables,v);
            int s=(seen.contains(describe(q))?10000:0)
                +(popcount(q.side[0]|q.side[1])==6?4000:0)
                +(v.count&&(q.side[1]&bit(v.moves[0].to))?470:0)
                +(m.promotion==King?100:0)-20*v.count;
            if(s>best){best=s;jbest=j;}
        }
        require(jbest>=0);
        cout.put(char(jbest));++decisions;
        push(b.after(ms.moves[jbest]));
    }
    void run(const Board& b){
        push(b);
        while(!pending.empty()){
            auto q=pending.front();pending.pop_front();visit(q);
        }
        cerr<<seen.size()<<' '<<decisions<<' '<<replies<<' '<<draw<<' '<<positive<<' '<<secs()<<'\n';
    }
};
}
int main(int argc,char**argv)try{
    require(argc==4);
    initialize();require(load_tables()!=0);
    ifstream f(argv[1],ios::binary);
    f.read((char*)W.get(),cells);f.read((char*)B.get(),cells);require(bool(f));
    restore(argv[2]);
    auto b=Audit{{},{}}.start(argv[3]).board;
    Plan p;p.run(b);
    return !cout;
}catch(exception& e){cerr<<e.what()<<'\n';return 1;}
