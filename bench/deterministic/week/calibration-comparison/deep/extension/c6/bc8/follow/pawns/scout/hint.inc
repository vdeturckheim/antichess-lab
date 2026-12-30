// An optional move source. No imported outcome or position is treated as
// safe. Candidate streams still need the two independent policy checkers.
#include <unordered_set>

struct Hints {
    using Index=uint8_t;
    unordered_map<Id,Index,Hash> choices;
    size_t used=0;
    // Exact orientation is necessary: a file reflection or rotation can
    // reorder move indices. Do not use the donor's symmetry-reduced key
    // for this second, cross-stream dictionary.
    static Id key(const Board& b){
        Id x{b.side[0]|b.side[1],uint64_t(b.turn+2*(b.ep+1))};
        if(popcount(x.occ)>13)throw runtime_error("large donor");
        for(Bits s=x.occ;s;s&=s-1){
            Bits q=bit(low(s));
            unsigned t=1;
            while(t<=6&&!(b.pieces[t]&q))++t;
            require(t<=6);
            x.men=(x.men<<4)|(t+(b.side[1]&q?8:0));
        }
        return x;
    }
    void read(unsigned owner,uint64_t cap){
        auto root=getenv("HINT_KEY");
        auto file=getenv("HINT_MOVES");
        if(!root&&!file)return;
        if(!root||!file)throw runtime_error("set HINT_KEY and HINT_MOVES together");
        ifstream input(file,ios::binary);
        if(!input)throw runtime_error("missing donor");
        input.seekg(0,ios::end);
        auto len=input.tellg();
        if(len<0||uint64_t(len)>cap)throw runtime_error("donor size");
        input.seekg(0);
        choices.reserve(size_t(len));
        unordered_set<Id,Hash> seen;
        seen.reserve(min<uint64_t>(cap,2*uint64_t(len)+64));
        deque<Board> q;
        auto add=[&](const Board& b){
            if(!b.side[owner])return;
            require(b.side[owner^1]);
            if(seen.insert(id(b)).second){
                if(seen.size()>cap)throw runtime_error("donor state cap");
                q.push_back(b);
            }
        };
        Audit a{{},{}};
        add(a.start(root).board);
        // Recreate the producer's queue, intentionally allowing a partial
        // stream. The input supplies move suggestions only through EOF.
        while(!q.empty()&&input.peek()!=EOF){
            Board b=q.front();q.pop_front();
            MoveBuffer<MaxMoves> buf;expand(b,tables,buf);
            require(buf.count>=0&&buf.count<=MaxMoves);
            if(!buf.count){require(unsigned(b.turn)==owner);continue;}
            sort(buf.moves,buf.moves+buf.count,[](Move x,Move y){
                return uciOrder(x)<uciOrder(y);
            });
            if(unsigned(b.turn)==owner){
                int j=input.get();
                require(j>=0&&j<buf.count);
                if(popcount(b.side[0]|b.side[1])<=13)choices.emplace(key(b),Index(j));
                add(b.after(buf.moves[j]));
            }else{
                for(int i=0;i<buf.count;++i)add(b.after(buf.moves[i]));
            }
        }
        require(input.peek()==EOF&&!input.bad());
        cerr<<"donor "<<seen.size()<<" imported "<<choices.size()<<'\n';
    }
    int get(const Board& b){
        if(choices.empty()||popcount(b.side[0]|b.side[1])>13)return -1;
        auto i=choices.find(key(b));
        if(i==choices.end())return -1;
        ++used;
        return i->second;
    }
};
