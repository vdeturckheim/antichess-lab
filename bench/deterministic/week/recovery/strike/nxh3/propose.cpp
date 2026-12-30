#define ANTICHESS_BITS_LIBRARY
#include "bench/deterministic/week/shortcut/bits.cpp"
#include "bench/deterministic/week/bridge/wdl_filter.hpp"
#include <unordered_map>
#include <fstream>
#include <deque>
#include "kd8/large.hpp"
#include "kd8/order.hpp"
using namespace anti;
using namespace std;
struct Id{uint64_t occ=0,men=0;bool operator==(const Id&)const=default;};
struct Hash{size_t operator()(Id a)const{return (a.occ*0x9e3779b97f4a7c15ULL)^a.men;}};
#if defined(SMALL_ORBITS)
#include "kd8/orbit.inc"
#else
Id id(const Board& b){
    Id x{b.side[0]|b.side[1],uint64_t(b.turn+2*(b.ep+1))};
    if(popcount(x.occ)>13)return {x.occ,largeBoardId(b)};
    for(Bits s=x.occ;s;s&=s-1){
        Bits q=bit(low(s));unsigned t=1;while(!(b.pieces[t]&q))++t;
        x.men=(x.men<<4)|(t+(b.side[1]&q?8:0));
    }return x;
}
#endif
struct Node {int8_t status=0;int prior=-1;};
struct Search{
    unsigned owner=0;
    unordered_map<Id,Node,Hash> graph;
    uint64_t visits=0,cap=0;
    // Sort lexicographically by UCI so the same byte is portable across
    // generators with different internal move orders.
    vector<Move> moves(const Board& b){
        MoveBuffer<MaxMoves> v;expand(b,tables,v);
        require(v.count>=0&&v.count<=MaxMoves);
        vector<Move> out(v.moves,v.moves+v.count);
        sort(out.begin(),out.end(),[](Move m, Move n){return uciOrder(m)<uciOrder(n);});return out;
    }
    // The seed list proposes one side's moves only. Every reply will be
    // generated afresh and no position in the list is a trusted outcome.
    void seed(const string& origin,const Board& p,const string& file){
        ifstream src(file);
        if(!src)throw runtime_error("missing seed file");
        string row;
        while(getline(src,row)){
            string_view s(row);s=s.substr(0,s.find('\t'));
            require(s.starts_with(origin));s.remove_prefix(origin.size());
            Board b=p;
            while(!s.empty()){
                auto opts=moves(b);
                size_t i=0;
                while(i<opts.size()&&!s.starts_with(uci(opts[i])))++i;
                require(i<opts.size());
                if(b.turn==owner){auto& h=graph[id(b)];h.prior=int(i);}
                s.remove_prefix(uci(opts[i]).size());
                b=b.after(opts[i]);
            }
        }
        if(!src.eof())throw runtime_error("failed reading seeds");
        cerr<<"seed "<<graph.size()<<'\n';
    }
    int label(const Board& b){
        if(!b.side[owner])return 1;
        if(!b.side[owner^1])return -1;
        if(popcount(b.side[0]|b.side[1])>6)return 0;
        int v=wdl_filter::query(b);
        if(!v)return 0;
        return v==2||v==(b.turn!=owner?-1:1)?1:-1;
    }
    int weight=0;
    ifstream replay;
    void run(Board p){
        deque<Board> q;
        auto add=[&](Board b){
            if(!b.side[owner])return;
            require(b.side[owner^1]);
            Node& h=graph[id(b)];
            if(!h.status){h.status=1;q.push_back(b);}
        };
        add(p);
        while(!q.empty()){
            Board b=q.front();q.pop_front();
            auto opts=moves(b);
            ++visits;
            if(visits%250000==0)cerr<<visits<<" total "<<graph.size()<<" probes "<<wdl_filter::probes<<" pending "<<q.size()<<'\n';
            if(graph.size()>cap)throw runtime_error("budget");
            if(!opts.size()){require(b.turn==owner);continue;}
            if(b.turn!=owner){for(auto m:opts)add(b.after(m));continue;}
            // A checkpoint supplies choices only through its last complete
            // byte. Reconstruct the same graph and frontier while reading.
            if(replay&&replay.peek()!=EOF){
                int idx=replay.get();
                require(idx>=0&&idx<int(opts.size()));
                cout.put(char(idx));add(b.after(opts[idx]));continue;
            }
            auto& h=graph.at(id(b));
            if(h.prior>=0){
                cout.put(char(h.prior));add(b.after(opts[h.prior]));continue;
            }
            // Favor already-reached nodes, forced captures and central
            // destinations. Every candidate still needs independent replay.
            vector<pair<int,int>> order;
            for(int j=0;j<int(opts.size());j++){
                auto m=opts[j];auto t=b.after(m);
                if(!t.side[owner^1])continue;
                MoveBuffer<MaxMoves> r;expand(t,tables,r);
                if(r.count<=0)continue;
                int score=(graph.contains(id(t))?100000:0);
                int dist=abs(2*(m.to%8)-7)+abs(2*(m.to/8)-7);
                score+=((t.side[owner]&bit(r.moves[0].to))?400:0)-r.count*20-weight*dist;
                if(score<10000)for(int z=0;z<r.count;++z)
                    if(graph.contains(id(t.after(r.moves[z]))))score+=125;
                order.emplace_back(-score,j);
            }
            sort(order.begin(),order.end());
            bool ok=false;
            for(auto [s,j]:order){
                auto t=b.after(opts[j]);
                if(graph.contains(id(t))||label(t)>0){
                    cout.put(char(j));add(t);ok=true;break;
                }
            }
            if(!ok)throw runtime_error("no safe candidate, prefix only");
        }
        require(replay.peek()==EOF&&!replay.bad());
        cerr<<"processed "<<visits<<" labels "<<wdl_filter::probes<<'\n';
    }
};
int main(int argc,char**argv)try{
    ios::sync_with_stdio(false);cin.tie(nullptr);
    if(argc!=6 && !(argc==7 && string_view(argv[6])=="black"))throw runtime_error("usage: propose KEY SEEDS CAP CENTER_WEIGHT PREFIX [black]");
    require(getenv("WDL")&&load_tables()>0);
    Audit a{{},{}};
    auto p=a.start(argv[1]);
    Search s;s.owner=argc==7;s.cap=stoull(argv[3]);s.weight=stoi(argv[4]);
    require(s.weight>=0&&s.weight<100000);
    s.graph.reserve(min<uint64_t>(23000000,s.cap));s.replay.open(argv[5],ios::binary);
    if(!s.replay)throw runtime_error("missing policy prefix");
    s.seed(argv[1],p.board,argv[2]);s.run(p.board);
    return !cout.flush();
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
