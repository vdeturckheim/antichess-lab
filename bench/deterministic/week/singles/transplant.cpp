// Borrow parts of a White winning plan when either side changes one
// earlier move. A failed transplant still exposes checked siblings and
// legally reachable obligations in the new history.
#define ANTICHESS_COMBINE_LIBRARY
#include "../../combine/combine.cpp"
using namespace std;
namespace {
#include "../parallel/adapt.hpp"
struct Projection {
    Sketch& sketch;
    unsigned layers;
    Store& found;
    size_t reached=0, reused=0, dead=0, expanded=0;
    vector<string> missing;
    void project(const string& k,int id,unsigned depth){
        ++expanded;
        if(found.contains(k)){
            if(found.at(k).win!=sketch.nodes[id].win)++dead;
            else ++reused;
            return;
        }
        Replay path{{},{}};
        Start pos;
        try {pos=follow(k,path);}
        catch(const runtime_error&){++dead;return;}
        const auto& node=sketch.nodes[id];
        const auto& b=pos.board;
        sketch.output.clear();
        sketch.fuel=12000;
        if(sketch.write(b,id)){
            try{
                auto p=verify(k,sketch.output);
                if(p.win!=node.win)throw runtime_error("wrong sign");
                retain(found,k,move(p));
                ++reached;
                return;
            }catch(const runtime_error&){/* try a smaller piece */}
        }
        auto moves=legal(b);
        if(!moves.count || node.edges.empty() || depth>=layers){
            missing.push_back(k);return;
        }
        for(int i=0;i<moves.count;i++){
            auto u=Replay::uci(moves.items[i]);
            for(auto& child:node.edges)if(child.move==u){
                project(k+u,child.next,depth+1);
                if(node.win)return;
                break;
            }
            if(!node.win){
                bool included=false;
                for(auto& child:node.edges)if(child.move==u){included=true;break;}
                if(!included)missing.push_back(k+u);
            }
        }
        // A forced replacement is still just a proposal. No game value
        // flows from the template into the destination.
        if(node.win){
            if(moves.count==1)project(k+Replay::uci(moves.items[0]),node.edges.at(0).next,depth+1);
            else missing.push_back(k);
        }
    }
};
}
int main(int argc,char** argv)try{
    if(argc!=4)throw runtime_error("usage: transplant TARGETS DONORS PLIES");
    unsigned limit=stoul(argv[3]);
    if(limit>30)throw runtime_error("depth");
    ifstream f(argv[1]),in(argv[2]);
    string k,row;
    set<string> targets;
    while(f>>k){
        Replay r{{},{}};
        if(k.size()!=25||follow(k,r).board.side||!targets.insert(k).second)
            throw runtime_error("bad White target");
    }
    Store found;
    ofstream todo("missing.tsv"),stats("projections.tsv");
    while(getline(in,row)){
        auto i=row.find('\t');
        if(i!=25)throw runtime_error("bad source");
        auto donor=row.substr(0,i);
        auto proof=verify(donor,row.substr(i+1));
        if(!proof.win)throw runtime_error("wrong direction");
        Sketch sketch(proof);
        for(auto& key:targets){
            if(key==donor || key.substr(0,17)!=donor.substr(0,17))continue;
            if(key.substr(17,4)!=donor.substr(17,4)&&key.substr(21)!=donor.substr(21))continue;
            Projection plan{sketch,limit,found};
            plan.project(key,0,0);
            stats<<key<<'\t'<<donor<<'\t'<<plan.expanded<<'\t'<<plan.reached<<'\t'
                 <<plan.reused<<'\t'<<plan.dead<<'\t'<<plan.missing.size()<<'\n';
            for(auto& item:plan.missing)todo<<key<<'\t'<<donor<<'\t'<<item<<'\n';
        }
    }
    for(auto& [key,p]:found)cout<<key<<'\t'<<p.json<<'\n';
    if(!in.eof()||!f.eof()||!stats.flush()||!todo.flush()||!cout.flush())throw runtime_error("I/O");
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
