// A loss strategy has to cover exactly the defender's legal moves. Try
// matching that move set even on other layouts, then replay every descendant.
#define REPLAY_SUBTREE
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#include <unordered_map>
#include <array>
using namespace std;
namespace {
int men(const Position& p){
    return count_if(p.squares,p.squares+64,[](auto pc){return pc!=0;});
}
string signature(const Position& p) {
    auto list=legal(p);
    array<uint16_t, MaxMoves> packed;
    for(int i=0;i<list.count;++i){
        auto m=list.items[i];
        packed[i]=m.from|(m.to<<6)|(m.promotion<<12);
    }
    sort(packed.begin(),packed.begin()+list.count);
    string key{char(p.side),char(men(p))};
    key.append((char*)packed.data(),2*list.count);
    return key;
}
struct Request{
    string key;
    Start root;
    vector<Position> history;
    string json;
    unsigned tries=0;
};
struct Edge{size_t id;string move;};
vector<Request> requests;
unordered_map<string,vector<Edge>> indexByMoves;
size_t losses=0,matches=0,tried=0,nodes=0;
void collect(const Position& p,string_view json,bool){
    ++nodes;
    if(!json.starts_with("{\"outcome\":\"loss\"")||men(p)<24)return;
    ++losses;
    auto found=indexByMoves.find(signature(p));
    if(found==indexByMoves.end())return;
    ++matches;
    for(auto& e:found->second){
        auto& q=requests[e.id];
        if(!q.json.empty()||q.tries>=5000)continue;
        auto state=q.root;
        Replay r{json,q.history};
        if(!e.move.empty()){
            auto l=legal(state.board);
            for(int i=0;i<l.count;++i){
                auto m=l.items[i];
                if(Replay::uci(m)!=e.move)continue;
                r.path.push_back(state.board);
                state.clock=state.board.squares[m.to]||kind(state.board.squares[m.from])==Pawn?0:state.clock+1;
                state.board=play(state.board,m);
                break;
            }
        }
        if(equal(p.squares,p.squares+64,state.board.squares))continue;
        ++tried;
        ++q.tries;
        try{
            if(r.check(state.board,state.clock)||!r.json.empty())continue;
            string candidate=e.move.empty()?string(json):
                "{\"outcome\":\"win\",\"children\":[{\"move\":\""+e.move+"\",\"proof\":"+string(json)+"}]}";
            Replay audit{candidate,q.history};
            if(audit.check(q.root.board,q.root.clock)==e.move.empty()||!audit.json.empty())continue;
            q.json=move(candidate);
        }catch(const runtime_error&){continue;}
    }
}
}
int main(int argc,char** argv)try{
    if(argc!=2)throw runtime_error("shape keys.txt <sources.tsv");
    ifstream in(argv[1]);
    string key,json;
    while(getline(in,key)){
        Replay r{{},{}};
        Start s=follow(key,r);
        auto id=requests.size();
        requests.push_back({key,s,r.path,{}});
        indexByMoves[signature(s.board)].push_back({id,{}});
        auto moves=legal(s.board);
        for(int i=0;i<moves.count;++i){
            auto m=moves.items[i];
            indexByMoves[signature(play(s.board,m))].push_back({id,Replay::uci(m)});
        }
    }
    if(!in.eof())return 2;
    while(getline(cin,key,'\t')&&getline(cin,json)){
        Replay replay{json,{}};
        auto s=follow(key,replay);
        replay.visitSubtree=collect;
        replay.check(s.board,s.clock);
        if(!replay.json.empty())throw runtime_error("source trailing data");
    }
    for(auto& r:requests)if(!r.json.empty())cout<<r.key<<'\t'<<r.json<<'\n';
    cerr<<"nodes="<<nodes<<" losses="<<losses<<" matches="<<matches<<" tried="<<tried<<'\n';
    return cin.eof()&&cout.flush()?0:2;
}catch(const exception& e){cerr<<e.what()<<'\n';return 3;}
