#define LAYER_LIBRARY
#include "../locked/layer.cpp"
#include "bridge/wdl_filter.hpp"
namespace {
constexpr unsigned slots=64u*64*pairs;
unique_ptr<uint8_t[]> all[3][8][2]; // layer 0 for no loose pawn, then 7 pawn squares
int loose[7]={14,15,22,23,30,31,38};
void obtain(int p,int lo,int hi,string name){
    ifstream f(name,ios::binary);
    for(int k=lo;k<=hi;++k)for(int j=0;j<2;++j){
        auto amount=k?slots:cells;
        auto& r=all[p][k][j];
        r=make_unique<uint8_t[]>(amount);f.read((char*)r.get(),amount);require(bool(f));
    }
}
void tables_read(){
    obtain(0,0,0,"cut");
    obtain(1,0,0,"lowcut");
    obtain(2,0,0,"float.bin");
    obtain(0,1,5,"optimistic.rank");obtain(0,6,7,"top");
    obtain(1,1,7,"lower-pre");obtain(2,1,7,"float-pre");
}
// Values 1..99 are local search ranks. Keep probes and promotions
// outside the model explicit so that they cannot be used in a final path.
int rankbefore(const Board& b){
    if(popcount(b.side[0]|b.side[1])<7){
        int v=wdl_filter::query(b);
        return !v?240:(v==(b.turn?-1:1)?1:255);
    }
    auto n=two(b.side[0]&b.pieces[Knight]);
    auto a=low(b.side[0]&b.pieces[King]);
    auto h=b.side[1]&b.pieces[King];
    int p=(b.side[0]&b.pieces[Pawn]&bit(28))?0:(b.side[1]&b.pieces[Pawn]&bit(28))?1:2;
    auto x=b.side[1]&b.pieces[Pawn]&~(bit(28)|bit(36));
    if(!x){
        if(popcount(h)!=2)return 230;
        return all[p][0][b.turn][addr(a,n,two(h))];
    }
    auto z=lower_bound(loose,loose+7,low(x))-loose;
    require(z<7&&loose[z]==low(x)&&popcount(h)==1);
    return all[p][z+1][b.turn][(a*pairs+n)*64+low(h)];
}
uint64_t ident(const Board& b){
    uint64_t v=1;
    for(int p=1;p<=6;++p)for(Bits x=b.pieces[p];x;x&=x-1){
        int i=low(x);
        if(p==Pawn&&(b.side[0]&bit(i)))continue;
        v=(v<<10)|(p<<7)|((b.side[1]&bit(i))?64:0)|i;
    }
    return (v<<2)|(2*bool(b.side[0]&b.pieces[Pawn]&bit(28)))|b.turn;
}
struct Follow{
    unordered_set<uint64_t> visited;
    ofstream table,missing,open,policy;
    explicit Follow(string dir):table(dir+".plan"),missing(dir+".missing"),open(dir+".open"),policy(dir+".moves"){}
    void go(const Board& b,string key){
        int val=rankbefore(b);
        if(val==1&&popcount(b.side[0]|b.side[1])==6){table<<key<<'\n';return;}
        if(val==240){missing<<key<<'\n';return;}
        if(val==230||val>99||!val){open<<key<<'\n';return;}
        if(!visited.insert(ident(b)).second)return;
        MoveBuffer<MaxMoves> ms;
        expand(b,tables,ms);
        require(ms.count>0);
        int target=-1,best=1000;
        for(int i=0;i<ms.count;++i){
            auto a=ms.moves[i];
            auto q=b.after(a);
            if(b.turn){go(q,key+uci(a));continue;}
            int r=rankbefore(q);
            if(r==240)r=101;
            else if(r>99||r<=0)continue;
            else if(!(b.side[1]&bit(a.to))&&!(b.pieces[Pawn]&bit(a.from))&&r>=val)continue;
            if(r<best){best=r;target=i;}
        }
        if(!b.turn){
            if(target<0){open<<key<<'\n';return;}
            auto m=ms.moves[target];policy<<key<<uci(m)<<'\n';go(b.after(m),key+uci(m));
        }
    }
};
}
int main(int argc,char** argv)try{
    require(argc==2);initialize();require(load_tables());
    tables_read();
    int i=0;
    for(string key;cin>>key;){
        Follow f(string(argv[1])+to_string(++i));
        f.go(Audit{{},{}}.start(key).board,key);
        cerr<<i<<' '<<f.visited.size()<<'\n';
    }
    return 0;
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
