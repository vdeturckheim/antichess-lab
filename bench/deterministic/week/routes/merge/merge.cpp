// Extract a partial strategy from one or more repair checkpoints.
// A checkpoint contributes candidate edges, never an outcome.
#define ANTICHESS_COMBINE_LIBRARY
#include "../../../combine/combine.cpp"
#include "../../book.hpp"
#include <cctype>
#include <cstdint>
#include <filesystem>
#include <sstream>
using namespace std;

namespace {
constexpr uint64_t inf = uint64_t(1)<<50;
struct Node {
    string path, proof, board;
    vector<Node*> children;
    uint64_t gaps=inf, size=0;
    bool own=false;
};
struct Compiler {
    ledger::Library db;
    bool target;
    map<string,set<string>> edges;
    map<string,Node> graph;
    set<string> distinct;
    ofstream solved, pending, choices;
    size_t hits=0, written=0, nodes=0, unsafe=0;

    Compiler(const char* file, bool side, const filesystem::path& d):
        db(file), target(side), solved(d/"solved"), pending(d/"pending"), choices(d/"choices") {}

    void read(const string& root,const char* file) {
        ifstream f(file);
        string row;
        size_t rows=0;
        if(!f)throw runtime_error("missing graph");
        while(getline(f,row)) {
            ++rows;
            istringstream s(row);
            string path, extra;
            unsigned tries;
            if(!(s>>path>>tries) || s>>extra || !path.starts_with(root))
                throw runtime_error("bad checkpoint");
            while(path.size()>root.size()){
                auto n=path.size();
                auto step=isdigit(static_cast<unsigned char>(path.back())) ? 4u : 5u;
                if(n-root.size()<step)throw runtime_error("partial move");
                auto move=path.substr(n-step);
                path.resize(n-step);
                if(!edges[path].insert(move).second)break;
            }
        }
        if(!f.eof()||f.bad()||!rows)throw runtime_error("graph read failed");
    }
    Node& visit(const string& k) {
        auto& p=graph[k];
        if(!p.path.empty())return p;
        if(graph.size()>900000)throw runtime_error("graph limit");
        p.path=k;
        Replay h{{},{}};
        Start s;
        try{s=follow(k,h);}catch(const runtime_error& e){
            string_view message=e.what();
            if(message!="prefix repetition" && message!="prefix draw risk" &&
               message!="prefix too deep")throw;
            ++unsafe;
            return p;
        }
        p.own=bool(s.board.side)==target;
        p.board=ledger::identity(s.board);
        auto moves=legal(s.board);
        bool opp=false;
        for(auto pc:s.board.squares)if(pc && color(pc)!=s.board.side)opp=true;
        if(!opp || !moves.count) {
            auto terminal=compose(k,{});
            if(!terminal)throw runtime_error("bad terminal");
            if(terminal->win==p.own){
                p.proof=move(terminal->json);p.size=1;p.gaps=0;
            }
            return p;
        }
        if(auto result=db.find(k,s.board)){
            ++hits;
            if((result->sign==1)==p.own){
                p.gaps=0;p.proof=move(result->json);p.size=result->nodes;
            }
            return p;
        }
        const auto& known=edges[k];
        unsigned seen=0;
        if(!p.own){p.gaps=0;p.size=1;}
        for(int i=0;i<moves.count;i++){
            auto m=Replay::uci(moves.items[i]);
            bool in=known.contains(m);
            seen+=in;
            // At a choice node we may only use a proposed move. At a
            // reply node every legal continuation is an obligation.
            if(p.own && !in)continue;
            auto& q=visit(k+m);
            if(!p.own){
                p.children.push_back(&q);
                p.gaps=min(inf,p.gaps+q.gaps);
                p.size+=q.size;
            }else if(q.gaps<inf && tuple(q.gaps,q.size+1)<tie(p.gaps,p.size)){
                p.children={&q};
                p.gaps=q.gaps;p.size=q.size+1;
            }
        }
        if(seen!=known.size())throw runtime_error("illegal edge");
        if(p.own && p.children.empty() && seen<moves.count)p.gaps=1;
        return p;
    }
    void emit(ostream& out,const Node& p) {
        if(p.gaps)throw runtime_error("incomplete proof");
        if(!p.proof.empty()){out<<p.proof;return;}
        out<<(p.own ? R"({"outcome":"win","children":[)" : R"({"outcome":"loss","children":[)");
        bool sep=false;
        for(auto q:p.children){
            if(sep)out<<',';
            sep=true;
            out<<R"({"move":")"<<q->path.substr(p.path.size())<<R"(","proof":)";
            emit(out,*q);out<<'}';
        }
        out<<"]}";
    }
    void exportCut(const Node& p) {
        if(p.gaps==inf)throw runtime_error("blocked strategy");
        if(!p.gaps){
            if(!p.own)throw runtime_error("unexpected witness");
            ostringstream out;emit(out,p);
            auto result=ledger::replay(p.path,move(out).str());
            if(result.sign!=1 || result.nodes!=p.size)throw runtime_error("checkout failed");
            solved<<p.path<<'\t'<<result.json<<'\n';
            ++written;nodes+=p.size;
        }else if(p.children.empty()){
            if(!p.own)throw runtime_error("missing legal replies");
            pending<<p.path<<'\n';
            distinct.insert(p.board);
        }else{
            if(p.own)choices<<p.path<<'\t'<<p.children.front()->path.substr(p.path.size())<<'\t'<<p.gaps<<'\n';
            for(auto q:p.children)exportCut(*q);
        }
    }
};
}
int main(int argc,char** argv)try{
    if(argc<6)throw runtime_error("usage: merge DB ROOT white|black NEW_DIR GRAPH...");
    string side=argv[3];
    if(side!="white" && side!="black")throw runtime_error("side");
    if(!filesystem::is_regular_file(argv[1]))throw runtime_error("missing library");
    if(!filesystem::create_directory(argv[4]))throw runtime_error("new output required");
    Compiler c(argv[1],side=="black",argv[4]);
    for(int i=5;i<argc;i++)c.read(argv[2],argv[i]);
    auto& root=c.visit(argv[2]);
    if(!root.own)throw runtime_error("root must be a choice");
    c.exportCut(root);
    c.pending.close();c.solved.close();c.choices.close();
    if(!c.pending||!c.solved||!c.choices)throw runtime_error("output failed");
    cout<<root.path<<'\t'<<c.graph.size()<<'\t'<<c.hits<<'\t'<<c.unsafe<<'\t'
        <<root.gaps<<'\t'<<c.distinct.size()<<'\t'<<c.written<<'\t'<<c.nodes<<'\n';
    return 0;
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
