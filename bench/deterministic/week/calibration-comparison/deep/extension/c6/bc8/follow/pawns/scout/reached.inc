            // With this score range a reached target always beats any
            // other candidate. Preserve the old tie-break (first UCI
            // move) without expanding every other reply's grandchildren.
            // Known: >=100000-20*512-32*14=89312. Other: <=400+125*512=64400.
            const bool early=(weight<=32&&MaxMoves<=512);
            if(early){
                int best=-1,top=0;
                for(int j=0;j<int(opts.size());++j){
                    auto m=opts[j];auto t=b.after(m);
                    if(!t.side[owner^1]||!graph.contains(id(t)))continue;
                    MoveBuffer<MaxMoves> r;expand(t,tables,r);
                    if(r.count<=0)continue;
                    int dist=abs(2*(m.to%8)-7)+abs(2*(m.to/8)-7);
                    int score=100000+((t.side[owner]&bit(r.moves[0].to))?400:0)-r.count*20-weight*dist;
                    if(score>top){top=score;best=j;}
                }
                if(best>=0){
                    ++earlyHits;
                    cout.put(char(best));add(b.after(opts[best]));continue;
                }
            }
