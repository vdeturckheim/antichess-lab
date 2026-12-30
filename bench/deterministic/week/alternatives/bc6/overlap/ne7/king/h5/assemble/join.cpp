// Candidate assembly. Each input has a separate DFS namespace. The policy
// uses a shortest continuation when two sources choose different White moves.
// The final dual replay from 25...h5 is mandatory.
#include <fstream>
#include <limits>
#include <sstream>
#include "rank-keys.inc"
struct Stats {
    Key size = 1;
    unsigned height = 0, quiet = 0;
};
struct Data {
    uint64_t lo, hi;
    uint16_t height, shortest;
    uint8_t quiet, action, seen;
};
struct Assembly {
    StableTable<Key,Data,Hash> map;
    unsigned epoch=0, holes=0;
    size_t count=0, choices=0;
    bool output=false, ranks=false;
    Key gap=0;
    string missing;
    istream* in=nullptr;
    void next(){
        require(++epoch<255);
        count=choices=0;
    }
    Stats visit(Board b,unsigned depth=0) {
        // The last double steps in these histories precede the join root.
        // Reject a broader input instead of overlooking EP equivalence.
        require(depth<=512 && b.ep==-1);
        Key id=identify(b);
        if(output && depth==1 && id==gap){
            // A covered board cannot be reported as a missing root.
            require(map.find(id)==map.end());
            ++holes;
            cout<<"?\n";
            cerr<<"missing "<<missing<<"\n";
            return {};
        }
        auto [slot,fresh]=map.emplace(id,Data{});
        auto& x=slot->second;
        require(!output || !fresh);
        if(x.seen==epoch){
            require(x.lo || x.hi); // no active-stack reuse
            return {Key(x.hi)<<64 | x.lo,x.height,x.quiet};
        }
        ++count;
        x.seen=epoch;
        x.lo=x.hi=0;
        MoveBuffer<MaxMoves> a;
        expand(b,tables,a);
        require(a.count<=MaxMoves && a.count<256);
        Stats r;
        int idx=0;
        if(a.count<=0)require((a.count==0)==(b.turn==0));
        else {
            sort(a.moves,a.moves+a.count,[](Move x,Move y){return order(x)<order(y);});
            if(!b.turn){
                ++choices;
                if(output)idx=x.action;
                else if(ranks)idx=a.count==1?0:in->get();
                else {
                    string text;
                    require(bool(getline(*in,text)));
                    while(idx<a.count && uci(a.moves[idx])!=text)++idx;
                }
                require(idx>=0 && idx<a.count);
                if(output)cout<<uci(a.moves[idx])<<'\n';
            }
            r.quiet=1;
            for(int j=b.turn?0:idx;j<(b.turn?a.count:idx+1);++j){
                Move m=a.moves[j];
                auto c=visit(b.after(m),depth+1);
                require(c.size<=numeric_limits<Key>::max()-r.size);
                r.size+=c.size;
                r.height=max(r.height,c.height+1);
                if(!(b.pieces[Pawn]&bit(m.from)) && !(b.side[b.turn^1]&bit(m.to)))
                    r.quiet=max(r.quiet,c.quiet+1);
            }
            if(!output && !b.turn && (fresh || r.height<x.shortest ||
                    (r.height==x.shortest && idx<x.action))){
                x.action=idx;
                x.shortest=r.height;
            }
        }
        require(r.height<=512 && r.quiet<=99);
        x.lo=r.size;x.hi=r.size>>64;
        x.height=r.height;x.quiet=r.quiet;
        return r;
    }
    static string decimal(Key n){
        string s;
        do {s.push_back('0'+int(n%10));n/=10;}while(n);
        reverse(s.begin(),s.end());
        return s;
    }
    void ingest(string path,string meta){
        ifstream f(path,ios::binary);
        require(bool(f));
        in=&f;
        istringstream fields(meta);
        string k,sign,visits,junk;
        size_t states,decisions,height;
        require(bool(fields>>k>>sign>>visits>>states>>decisions>>height)
                && !(fields>>junk) && sign=="1");
        State start=Audit{{},{}}.start(k);
        require(!start.board.turn);
        next();
        auto r=visit(start.board);
        require(f.peek()==EOF && !f.bad() && start.quiet+r.quiet<=99);
        require(r.height==height && states==count && choices==decisions && decimal(r.size)==visits);
        cerr<<"source "<<k.substr(k.size()-4)<<" "<<count<<" "<<choices
            <<" distinct_so_far "<<map.size()<<'\n';
    }
};
}
int main(int argc,char** argv)try{
    ios::sync_with_stdio(false);
    cin.tie(nullptr);
    if(argc!=4) throw runtime_error("usage: join RXH3_KEY GAP_KEY_OR_DASH SOURCES");
    const string at=argv[1],hole=argv[2];
    auto s=Audit{{},{}}.start(at);
    require(s.board.turn==1);
    Assembly a;
    const bool partial=hole!="-";
    if(partial){
        require(hole==at+"f7g6");
        a.gap=identify(Audit{{},{}}.start(hole).board);
        a.missing=hole;
    }
    ifstream manifest(argv[3]);
    string kind,path,line;
    while(manifest>>kind>>path){
        require(bool(getline(manifest,line)));
        require(kind=="dag" || kind=="rank");
        a.ranks=kind=="rank";
        a.ingest(path,line);
    }
    require(manifest.eof()&&!manifest.bad() && a.epoch==(partial?9u:10u));
    // The shell and final replay both check these captures and recaptures.
    cout<<"g3g4\nh2h3\nh1h3\n";
    a.output=true;
    a.next();
    // Only this new root lacks an imported entry.
    a.map.emplace(identify(s.board),Data{});
    auto r=a.visit(s.board);
    require(s.quiet+r.quiet<=99 && a.holes==unsigned(partial) && cout.flush());
    cerr<<"at_Rxh3 "<<a.count<<" choices "<<a.choices<<" holes "<<a.holes<<"\n";
    return partial?2:0;
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
