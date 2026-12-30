// Replay one donor outline against the new legal moves. Keep the highest
// complete Black wins below each failed parent, without trusting its status.
#define ANTICHESS_COMBINE_LIBRARY
#include "bench/deterministic/combine/combine.cpp"
#include <vector>
using namespace std;
#include "bench/deterministic/week/parallel/adapt.hpp"

namespace {
const string base="xc2c4b7b5c4b5d7d6";
struct Cut {
    const Sketch &donor;
    vector<Position> path;
    vector<pair<string,string>> wins;
    string json;
    size_t gaps=0;
    bool stop(const string& k){
        ++gaps;
        cerr<<k<<'\n';
        return false;
    }
    bool walk(int n,const string& k,const Position& b,int clock){
        auto moves=legal(b);
        bool opponent=false;
        for(auto x:b.squares)if(x&&color(x)!=b.side)opponent=true;
        if(!opponent||!moves.count){
            if(opponent!=bool(b.side))return stop(k);
            json+=opponent?R"({"outcome":"win","children":[]})":R"({"outcome":"loss","children":[]})";
            return true;
        }
        if(n<0||path.size()>=512||clock>=99)return stop(k);
        for(const auto &q:path)
            if(q.side==b.side&&equal(q.squares,q.squares+64,b.squares))return stop(k);
        const auto& node=donor.nodes.at(n);
        if(node.win!=bool(b.side))throw runtime_error("wrong donor turn");
        auto before=json.size(),prior=wins.size();
        json+=node.win?R"({"outcome":"win","children":[)":R"({"outcome":"loss","children":[)";
        bool complete=true;
        int used=0;
        for(int i=0;i<moves.count;++i){
            const auto m=moves.items[i];
            auto u=Replay::uci(m);
            int child=-1;
            for(const auto& edge:node.edges)if(edge.move==u){child=edge.next;break;}
            // On Black turns, the donor must name a legal winning choice.
            // On White turns, test every legal answer at the new position.
            if(child<0 && b.side)continue;
            if(used++)json+=',';
            json+=R"({"move":")"+u+R"(","proof":)";
            auto mark=json.size();
            auto key=k+u;
            bool reset=kind(b.squares[m.from])==Pawn||b.squares[m.to];
            path.push_back(b);
            if(walk(child,key,play(b,m),reset?0:clock+1)){
                wins.emplace_back(key,json.substr(mark));
                json+='}';
            } else complete=false;
            path.pop_back();
        }
        if(!used)complete=stop(k);
        if(complete){
            wins.resize(prior);
            json+="]}";
        } else json.resize(before);
        return complete;
    }
    void run(const string& target){
        Replay h{{},{}};
        auto s=follow(target,h);
        path=h.path;
        if(walk(0,target,s.board,s.clock))wins.emplace_back(target,std::move(json));
        if(wins.empty()&&!gaps)throw runtime_error("empty audit");
        for(auto &[key,j]:wins){
            auto p=verify(key,std::move(j));
            Replay f{{},{}};
            if(p.win!=bool(follow(key,f).board.side))throw runtime_error("wrong outcome");
            cout<<key<<'\t'<<p.json<<'\n';
        }
        if(!cout.flush()||!cerr.flush())throw runtime_error("write failure");
    }
};
}
int main(int argc,char** argv)try{
    if(argc!=2||string_view(argv[1]).size()!=4)
        throw runtime_error("usage: transfer THIRD_UCI <checked-donor-row");
    string line;
    if(!getline(cin,line)||cin.peek()!=EOF)throw runtime_error("expected one row");
    auto n=line.find('\t');
    string root=line.substr(0,n);
    if(root!=base+"a2a3c8h3g1h3"&&root!=base+"a2a3c8h3g2h3")
        throw runtime_error("wrong root");
    auto p=verify(root,line.substr(n+1));
    if(!p.win)throw runtime_error("wrong sign");
    Sketch donor(p);
    Cut cut{donor};
    cut.run(base+argv[1]+root.substr(base.size()+4));
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
