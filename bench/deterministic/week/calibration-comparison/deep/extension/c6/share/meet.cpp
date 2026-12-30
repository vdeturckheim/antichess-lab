// Index the exact 66-byte boards in verified donor trees. A hit only
// becomes a candidate after replay from the destination's full history.
#define ANTICHESS_COMBINE_LIBRARY
#include "combine.cpp"
#include <deque>
#include <unordered_map>
using namespace std;
namespace {
#include "adapt.hpp"
string id(const Position& b) {
    static_assert(sizeof b==66);
    return string(reinterpret_cast<const char*>(&b),sizeof b);
}
struct Search {
    deque<Proof> saved;
    unordered_map<string,string_view> index;
    size_t seen=0, hits=0, accepted=0, cap=0;
    void walk(const Sketch& tree,int i,Position b,string_view& text) {
        const auto& n=tree.nodes.at(i);
        auto saved=text;
        auto consume=[&](string_view s) {
            if(!text.starts_with(s))throw runtime_error("tree format");
            text.remove_prefix(s.size());
        };
        consume(n.win?R"({"outcome":"win","children":[)":R"({"outcome":"loss","children":[)");
        const auto moves=legal(b);
        bool first=true;
        for(auto& edge:n.edges) {
            if(!first)consume(",");
            first=false;
            consume(R"({"move":")");
            consume(edge.move);
            consume(R"(","proof":)");
            int j=0;
            while(j<moves.count&&Replay::uci(moves.items[j])!=edge.move)++j;
            if(j==moves.count)throw runtime_error("missing donor move");
            walk(tree,edge.next,play(b,moves.items[j]),text);
            consume("}");
        }
        consume("]}");
        if(n.edges.empty())return;
        auto sub=saved.substr(0,saved.size()-text.size());
        auto [it,fresh]=index.try_emplace(id(b),sub);
        if(!fresh&&it->second.size()>sub.size())it->second=sub;
    }
    void donor(const string& k,string text) {
        Replay path{{},{}};
        auto b=follow(k,path).board;
        auto p=verify(k,move(text));
        if(p.win==bool(b.side))return;
        saved.push_back(move(p));
        auto& src=saved.back();
        Sketch tree(src);
        string_view rest=src.json;
        walk(tree,0,b,rest);
        if(!rest.empty())throw runtime_error("trailing donor text");
    }
    void visit(const Position& b,string& path,unsigned remaining) {
        if(seen>=cap)return;
        ++seen;
        if(auto it=index.find(id(b));it!=index.end()) {
            ++hits;
            try {
                auto p=verify(path,string(it->second));
                cout<<path<<'\t'<<p.json<<'\n';++accepted;return;
            } catch(const runtime_error&) {}
        }
        if(!remaining)return;
        auto moves=legal(b);
        auto n=path.size();
        for(int i=0;i<moves.count && seen<cap;i++){
            auto m=moves.items[i];
            path+=Replay::uci(m);
            visit(play(b,m),path,remaining-1);
            path.resize(n);
        }
    }
};
}
int main(int argc,char **argv)try{
    if(argc!=5)throw runtime_error("usage: meet DONORS TARGETS PLIES VISITS_PER_TARGET");
    unsigned depth=stoul(argv[3]);
    Search search;
    search.cap=stoull(argv[4]);
    if(depth>12||!search.cap)throw runtime_error("invalid bound");
    ifstream donors(argv[1]),targets(argv[2]);
    string line;
    while(getline(donors,line)){
        auto tab=line.find('\t');
        if(tab==line.npos)throw runtime_error("malformed row");
        search.donor(line.substr(0,tab),line.substr(tab+1));
    }
    if(!search.index.size()||!donors.eof())throw runtime_error("empty or unreadable donor index");
    while(targets>>line){
        search.seen=search.hits=search.accepted=0;
        Replay path{{},{}};
        auto start=follow(line,path);
        search.visit(start.board,line,depth);
        cerr<<line<<'\t'<<search.index.size()<<'\t'<<search.seen<<'\t'<<search.hits<<'\t'<<search.accepted<<'\n';
    }
    if(!targets.eof()||!cout.flush())throw runtime_error("I/O error");
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
