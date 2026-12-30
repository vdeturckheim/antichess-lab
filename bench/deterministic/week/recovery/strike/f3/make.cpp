// Exact White reachability in a restricted antichess endgame. Black has
// a lone non-royal king. White has two named pieces and one pawn or its
// promotion, any subset of which can already have been captured.
// Each bit names a different square of the black king.
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#include <bit>
#include <chrono>
#include <tuple>
#include <unordered_set>
using namespace std;
using namespace anti;
using Bits = uint64_t;
constexpr int absent=64, countAll=6*65*65*65;
constexpr Bits mask(int i){return i==absent?0:Bits(1)<<i;}
Bits king(Bits x) {
    Bits h=((x&0xfefefefefefefefeULL)>>1)|((x&0x7f7f7f7f7f7f7f7fULL)<<1);
    return ((x|h)<<8)|((x|h)>>8)|h;
}
struct Layout {
    int a=absent,b=absent,c=absent,p=Pawn;
    int id() const{return (((p-1)*65+a)*65+b)*65+c;}
    Layout after(Move m) const {
        Layout w=*this;
        if(m.from==a)w.a=m.to;
        else if(m.from==b)w.b=m.to;
        else if(m.from==c){w.c=m.to;if(m.promotion)w.p=m.promotion;}
        else {
            if(m.to==a)w.a=absent;
            if(m.to==b)w.b=absent;
            if(m.to==c){w.c=absent;w.p=Pawn;}
        }
        return w;
    }
};
struct Row {
    Layout w;
    Bits valid,attacks,stale;
    int begin,end;
};
struct Edge {int dest,via;};
struct Table {
    int pa,pb;
    vector<Row> rows;
    vector<Edge> moves;
    vector<Bits> W,B;
    Table(int a,int b):pa(a),pb(b),W(countAll),B(countAll){}
    void add(Layout w) {
        Bits occ=mask(w.a)|mask(w.b)|mask(w.c);
        if(popcount(occ)!=(w.a!=64)+(w.b!=64)+(w.c!=64))return;
        if(w.p==Pawn && w.c!=absent && (w.c<8||w.c>=56))return;
        if(w.p!=Pawn && w.c==absent)return;
        Position pos;
        if(w.a!=absent)pos.squares[w.a]=pa;
        if(w.b!=absent)pos.squares[w.b]=pb;
        if(w.c!=absent)pos.squares[w.c]=w.p;
        Bits attacks=0,stale=~occ;
        if(w.c!=absent && w.p==Pawn) {
            if(w.c%8)attacks|=mask(w.c+7);
            if(w.c%8!=7)attacks|=mask(w.c+9);
        }
        auto list=legal(pos);
        int begin=moves.size();
        for(int j=0;j<list.count;++j) {
            auto m=list.items[j];
            int via=absent;
            if(pos.squares[m.from]==Pawn){
                if(m.to-m.from==16)via=m.from+8;
            } else attacks|=mask(m.to);
            stale&=mask(m.to)|mask(via);
            moves.push_back({w.after(m).id(),via});
        }
        rows.push_back({w,~occ,attacks,stale&~attacks,begin,(int)moves.size()});
        W[w.id()]=stale&~attacks;
    }
    void run() {
        rows.reserve(countAll);moves.reserve(35000000);
        for(int p=Pawn;p<=King;++p)for(int a=0;a<=64;++a)
            for(int b=0;b<=64;++b)for(int c=0;c<=64;++c)add({a,b,c,p});
        cerr<<"layouts "<<rows.size()<<" moves "<<moves.size()<<'\n';
        for(int step=1;step<256;++step) {
            uint64_t added=0;
            // If a capture is mandatory, every adjacent opposing piece
            // must be safe to give away. Otherwise every king step must
            // land on a previously reached White-to-play bit.
            for(auto& row:rows){
                auto w=row.w;int i=w.id();
                if(B[i]==row.valid)continue;
                Bits adjacent=0,bad=0;
                auto take=[&](int square,int child) {
                    if(square==absent)return;
                    Bits area=king(mask(square));
                    adjacent|=area;
                    if(!(W[child]&mask(square)))bad|=area;
                };
                take(w.a,Layout{64,w.b,w.c,w.p}.id());
                take(w.b,Layout{w.a,64,w.c,w.p}.id());
                take(w.c,Layout{w.a,w.b,64,Pawn}.id());
                Bits more=row.valid&~B[i]&~bad&(adjacent|~king(~W[i]));
                B[i]|=more;added+=popcount(more);
            }
            // A White capture of the lone king is a terminal Black win.
            // Quiet moves can win for White only if the king is outside
            // that attack mask. Pawn pushes also need a clear destination
            // (enforced by the destination row) and a clear path.
            for(auto& row:rows){
                int i=row.w.id();
                Bits need=row.valid&~row.attacks&~W[i];
                if(!need)continue;
                Bits win=0;
                for(int j=row.begin;j<row.end;++j){
                    auto edge=moves[j];
                    win|=B[edge.dest]&~mask(edge.via);
                    if(!(need&~win))break;
                }
                Bits more=win&need;
                W[i]|=more;added+=popcount(more);
            }
            if(!added){
                cerr<<"fixed point at pass "<<step<<'\n';
                return;
            }
        }
        throw runtime_error("distance overflow");
    }
    pair<Layout,int> decode(Position p) const {
        Layout w;
        int k=64;
        for(int i=0;i<64;++i) {
            int x=p.squares[i];
            if(!x)continue;
            if(x==(King|8)&&k==64)k=i;
            else if(x==pa&&w.a==64)w.a=i;
            else if(x==pb&&w.b==64)w.b=i;
            else if(!color(x)&&w.c==64){w.c=i;w.p=x;}
            else throw runtime_error("outside class");
        }
        if(k==64)throw runtime_error("no lone king");
        return {w,k};
    }
};

// Keep only the reachable White boards under one safe Black policy.
// Black has no pawns, so no en passant right can affect this subgame.
uint64_t packed(const Position& p) {
    uint64_t value=1;
    for(int i=0;i<64;++i)if(auto pc=p.squares[i])value=(value<<10)|(pc<<6)|i;
    return value*2+p.side;
}
Position decode(uint64_t value){
    Position p;p.side=value&1;value>>=1;
    while(value!=1){p.squares[value&63]=(value>>6)&15;value>>=10;}
    return p;
}
bool cmpmove(Move a,Move b){
    return tuple(a.from,a.to,a.promotion)<tuple(b.from,b.to,b.promotion);
}
struct Trap {
    vector<Bits> cut=vector<Bits>(countAll);
    bool center=true;
    unordered_set<uint64_t> visited;
    vector<uint64_t> pending;
    uint64_t choices=0,edges=0,terminals=0;
    void push(Position p){
        auto v=packed(p);
        if(visited.insert(v).second)pending.push_back(v);
    }
    void visit(Position p,const Table& table){
        auto moves=legal(p);
        bool w=false,b=false;
        for(auto x:p.squares)if(x){if(color(x))b=true;else w=true;}
        if(!w||!b||!moves.count){
            if(!w||(b&&!p.side))throw runtime_error("terminal White win");
            ++terminals;return;
        }
        sort(moves.items,moves.items+moves.count,cmpmove);
        if(!p.side){
            auto [layout,kingSq]=table.decode(p);
            cut[layout.id()]|=mask(kingSq);
            for(int i=0;i<moves.count;++i)push(play(p,moves.items[i]));
            edges+=moves.count;return;
        }
        int dest=-1;
        {
            int best=-100000;
            for(int i=0;i<moves.count;++i){
                Move m=moves.items[i];
                auto q=play(p,m);
                auto [u,k]=table.decode(q);
                auto id=u.id();
                if(table.W[id]&mask(k))continue;
                int score=visited.contains(packed(q))?300:0;
                auto r=legal(q);
                if(!r.count)continue;
                if(q.squares[r.items[0].to])score+=1000;
                // Once safety is known, prefer central landing squares
                // so unrelated White branches meet more often.
                int dx=abs((k%8)*2-7),dy=abs((k/8)*2-7);
                score-=r.count+(center?8*(dx+dy):0);
                if(score>best){best=score;dest=m.to;}
            }
            if(dest<0)throw runtime_error("no safe transition");
        }
        for(int i=0;i<moves.count;++i)if(moves.items[i].to==dest){
            push(play(p,moves.items[i]));++choices;++edges;return;
        }
        throw runtime_error("illegal or missing Black move");
    }
    void run(Position root,const Table& table){
        push(root);
        for(size_t i=0;i<pending.size();++i){
            visit(decode(pending[i]),table);

        }
        cerr<<"states "<<visited.size()<<" edges "<<edges<<" choices "<<choices<<" terminals "<<terminals<<'\n';
    }
};
int main(int argc,char**argv)try {
    static_assert(endian::native==endian::little);
    auto start=chrono::steady_clock::now();
    if(argc!=2 && !(argc==3 && string_view(argv[2])=="--plain"))
        throw runtime_error("make PREFIX [--plain]");
    Replay h{{},{}};
    auto root=follow(argv[1],h);
    Table t(King,Knight);
    auto [w,b]=t.decode(root.board);
    if(root.board.side || w.c==64 || w.p!=Pawn || w.a==64 || w.b==64)
        throw runtime_error("expected White KNP versus Black king, White to move");
    t.run();
    if(t.W[w.id()]&mask(b))throw runtime_error("root is in the White attractor");
    Trap tr;
    tr.center=argc==2;
    tr.run(root.board,t);
    cout.write(reinterpret_cast<char*>(tr.cut.data()),sizeof(Bits)*countAll);
    if(!cout.flush())throw runtime_error("write failed");
    cerr<<"seconds "<<chrono::duration<double>(chrono::steady_clock::now()-start).count()<<'\n';
}catch(const exception&e){cerr<<e.what()<<'\n';return 1;}
