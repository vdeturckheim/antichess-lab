// One white pawn vs one black knight. Probe the lab's black-pawn table
// after swapping colors and flipping ranks. Verify by bounded independent
// forward search, then replay the emitted strategy including opening history.
#include "path.hpp"
static unordered_map<uint64_t,int> memo;
static int sign(const Position& p,int depth,string* output=nullptr){
    uint64_t h=p.side;
    int n=0;
    for(int i=0;i<64;i++)if(p.squares[i]){
        h=h*1024+64*p.squares[i]+i;
        ++n;
    }
    h=h*64+depth;
    if(!output&&n==2)if(auto it=memo.find(h);it!=memo.end())return it->second;
    auto moves=legal(p);
    bool alone=true;
    for(auto pc:p.squares)if(pc&&color(pc)!=p.side)alone=false;
    if(alone||!moves.count){
        if(output)*output=alone?R"({"outcome":"loss","children":[]})":R"({"outcome":"win","children":[]})";
        return alone?-1:1;
    }
    if(!depth)return 0;
    if(output)while(depth>1 && sign(p,depth-1))--depth;
    int result=-1;
    vector<int> choices;
    for(int i=0;i<moves.count;i++){
        int next=sign(play(p,moves.items[i]),depth-1);
        if(next<0){
            choices={i};
            result=1;
            break;
        }
        if(!next)result=0;
        if(output)choices.push_back(i);
    }
    if(output&&result){
        *output=result>0?R"({"outcome":"win","children":[)":R"({"outcome":"loss","children":[)";
        bool first=true;
        for(auto i:choices){
            string child;
            auto m=moves.items[i];
            if(sign(play(p,m),depth-1,&child)!=-result)throw runtime_error("bad sign");
            if(!first)*output+=',';
            *output+="{\"move\":\""+Replay::uci(m)+"\",\"proof\":"+child+"}";
            first=false;
        }
        *output+="]}";
    }
    if(n==2)memo[h]=result;
    return result;
}
int main(int argc,char**argv){
    if(argc!=2)return 2;
    Mapping book(argv[1]);
    if(book.n!=6144)return 2;
    string key,fen;
    while(getline(cin,key,'\t')&&getline(cin,fen)){
        auto p=replayPrefix(key);
        int pawn=-1,knight=-1;
        for(int i=0;i<64;i++)if(auto pc=p.board.squares[i]){
            if(pc==Pawn)pawn=i^56;
            else if(pc==(Knight|8))knight=i^56;
            else throw runtime_error("expected PvN");
        }
        if(pawn<8||pawn>=56||knight<0)throw runtime_error("missing piece");
        if(pawn%8>=4){pawn^=7;knight^=7;}
        int idx=((pawn/8-1)*4+pawn%8)*128+knight*2+(1-p.board.side);
        int rank=((int16_t*)book.data)[idx], depth=abs(rank)-1;
        if(!rank||depth<1||depth>22||sign(p.board,depth-1))throw runtime_error("bad distance");
        string json;
        int answer=sign(p.board,depth,&json);
        if(!answer||(answer>0)!=(rank>0))throw runtime_error("table mismatch");
        Replay replay{json};replay.path=p.path;
        if(replay.check(p.board,p.clock)!=(answer>0)||!replay.json.empty())throw runtime_error("replay");
        cerr<<rank<<','<<replay.nodes<<'\n';
        cout<<key<<'\t'<<json<<'\n';
    }
}
