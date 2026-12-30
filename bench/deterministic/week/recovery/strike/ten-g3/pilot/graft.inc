// Only edit the winner's choice. A replacement must lead into a fully
// enumerated, already safe subgraph. A reversible edge strictly decreases
// quiet rank. Captures and pawn moves cannot be part of a cycle.
int graftLimit=0;
struct Ancestor { Board board; bool fixed; };
vector<Ancestor> repairOrder;
GuideMap<bool> anchor;
GuideMap<unsigned char> failed;
size_t graftChanges=0,descents=0;
int shorten(const Board& b,int cap,bool fixed){
    auto key=identify(b);
    auto rank=[&](Move m){
        Board next=b.after(m);
        auto child=marked.find(identify(next));
        if(child==marked.end() || !child->second || ((child->second-1)&256))return 255;
        if((b.pieces[Pawn]&bit(m.from))||(b.side[b.turn^1]&bit(m.to)))return 1;
        return int(child->second);
    };
    // A violation at the parent can require changing a much later move.
    // Only descend on the current policy along its longest quiet paths.
    auto reduce=[&](Move m){
        int cost=rank(m);
        if(cost<=cap || cost==255 || cap<=1 || descents>=budget)return cost;
        auto next=b.after(m);
        auto k=identify(next);
        // A failed tighter bound cannot rule out a looser one. The
        // reverse direction is safe to skip until the next pass.
        auto seen=failed.find(k);
        if(seen!=failed.end() && seen->second>=cap-1)return cost;
        ++descents;
        int alt=shorten(next,cap-1,anchor.find(k)!=anchor.end())+1;
        if(alt>cap)failed[k]=static_cast<unsigned char>(cap-1);
        return alt;
    };
    int q=0;
    MoveBuffer<MaxMoves> list;
    expand(b,tables,list);
    if(b.turn!=side){
        for(int i=0;i<list.count;++i)q=max(q,reduce(list.moves[i]));
    }else{
        auto old=prescribed.find(key);
        q=old==prescribed.end()?255:reduce(old->second);
        if(!fixed && q>cap){
            int best=q;
            Move choice{};
            for(int i=0;i<list.count;++i){
                int score=rank(list.moves[i]);
                if(score<best){best=score;choice=list.moves[i];}
            }
            if(best<=cap){
                prescribed[key]=choice;
                ++graftChanges;
                q=best;
            }
        }
    }
    if(q<=cap)marked.at(key)=q+1;
    return q;
}
void graft(const Board& root){
    size_t left=repairOrder.size();
    // A sibling visited later may supply a new safe alternative.
    for(int pass=0;left && pass<16;++pass){
        failed.clear();
        size_t before=left;
        for(auto& a:repairOrder){
            if(!((marked.at(identify(a.board))-1)&256))continue;
            if(shorten(a.board,graftLimit,a.fixed)<=graftLimit)--left;
        }
        if(before==left)break;
    }
    cerr<<"graft inspected "<<repairOrder.size()<<" changed "<<graftChanges
        <<" unresolved "<<left<<" root risk "<<bool((marked.at(identify(root))-1)&256)
        <<" descents "<<descents<<'\n';
}
