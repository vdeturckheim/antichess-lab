// Included in Search by make.sh. On a second pass, rank moves in the
// reversible part above each missing decision. A separate rank cache keeps
// old DTZ moves out of the minimax recurrence. No rank is a certificate.
// Zero leaves the legacy stop intact. A positive limit can only suspend
// a decision on our own turn, before traversing the proposed move.
unsigned pathLimit=0;
Search* rerank=nullptr;
GuideMap<bool> affected,unsafe;
Move escape{};
uint64_t revised=0;
int maxQuiet=0,quietLimit=254;
const Move* suggestion(Key key,const Board& b){
    auto old=prescribed.find(key);
    const Move *prior=old==prescribed.end()?nullptr:&old->second;
    if(!rerank)return prior;
    bool retry=affected.find(key)!=affected.end();
    if(!retry && prior)return prior;
    auto& graph=rerank->plans;
    if(retry && prior && unsafe.find(key)!=unsafe.end()){
        // The old choice reaches a known overlong path. Try replacing
        // it before the irreversible move which entered that subgraph.
        MoveBuffer<MaxMoves> list;
        expand(b,tables,list);
        int best=boundLimit+1;
        for(int i=0;i<list.count;++i){
            auto m=list.moves[i];
            if(uci(m)==uci(*prior))continue;
            auto next=b.after(m);
            Key child=identify(next);
            if(unsafe.find(child)!=unsafe.end() || closesCycle(b,m))continue;
            bool reset=(b.pieces[Pawn]&bit(m.from)) || (b.side[side^1]&bit(m.to));
            if(!possible(next,plans[child]))continue;
            int n=0;
            if(!reset){
                rerank->budget=budget-steps;
                rerank->steps=0;
                try{
                    n=rerank->bound(next,best-2);
                }catch(const Stop&){
                    steps+=rerank->steps;
                    throw;
                }
                steps+=rerank->steps;
            }
            if(n+1<best){
                escape=m;
                best=n+1;
                if(best==1)break;
            }
        }
        if(best<=boundLimit){++revised;return &escape;}
    }
    if(retry){
        // Charge each bounded search against the single run budget, even
        // when an attempted repair fails or the run is interrupted.
        rerank->budget=budget-steps;
        rerank->steps=0;
        try {
            for(int d=1;d<=boundLimit;++d)
                if(rerank->bound(b,d)<=d)break;
        } catch(const Stop&){
            steps+=rerank->steps;
            throw;
        }
        steps+=rerank->steps;
    }
    // A new board on the repair route can already have a ranked choice.
    // An unaffected saved strategy keeps its existing moves.
    auto it=graph.find(key);
    if(it==graph.end()||it->second.good==255||!it->second.good)return prior;
    auto& m=it->second.chosen;
    if(!prior || uci(m)!=uci(*prior))++revised;
    return &m;
}
