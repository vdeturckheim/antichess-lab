// Connect a partial Black strategy to full JSON trees and compact DAGs.
// Search hints never count as exits. Only the two external replays of
// the resulting stream can certify a new root at its actual clock.
#define CERT_LIBRARY
#define CERT_WIDE
#include "../../../hard-search/check-dag.cpp"
#define ANTICHESS_COMBINE_LIBRARY
#include "../../combine/combine.cpp"
#include <vector>
using namespace std;
#include "../parallel/adapt.hpp"
#include <filesystem>
#include <queue>

namespace {
struct Hint {
    string action;
    int height;
};
using Actions=unordered_map<string,Hint>;
struct Join {
    Actions trusted;
    unordered_map<string,set<string>> edges;
    unordered_set<string> seen,active;
    string base;
    ostream &out;
    unsigned holes=0;
    // Scheduling only. A counterexample may block a proposal, but it can
    // never supply a move or a terminal value for the proof being written.
    bool avoid=getenv("JOIN_COUNTER") && getenv("JOIN_SELECT");
    unordered_set<string> avoidBoards;
    void add(const string& board,string action,int height){
        auto [it,fresh]=trusted.try_emplace(board,Hint{action,height});
        auto& prev=it->second;
        if(!fresh && tie(height,action)<tie(prev.height,prev.action))prev={move(action),height};
    }
    int absorb(const Sketch &s,int i,Position b){
        auto& node=s.nodes.at(i);
        cert::check(node.win==bool(b.side),"wrong winner");
        auto moves=legal(b);
        int h=0;
        for(auto &e:node.edges){
            int j=0;
            while(j<moves.count && cert::code(moves.items[j])!=e.move)++j;
            cert::check(j<moves.count,"missing move");
            h=max(h,1+absorb(s,e.next,play(b,moves.items[j])));
        }
        if(h && b.side)add(cert::identity(b),string(node.edges.front().move),h);
        return h;
    }
    void path(const string& key,const Replay& r){
        if(!key.starts_with(base))return;
        size_t i=1;
        for(auto& b:r.path){
            size_t n=4;
            if(i+4<key.size() && string_view("nbqrk").find(key[i+4])!=string_view::npos){
                // A next move can start on the b-file. Match the legal move
                // instead of inferring promotion length from that character.
                auto moves=legal(b);
                for(int j=0;j<moves.count;++j)
                    if(moves.items[j].promotion && key.compare(i,5,cert::code(moves.items[j]))==0)n=5;
            }
            if(i>=base.size() && b.side)edges[cert::identity(b)].insert(key.substr(i,n));
            i+=n;
        }
        cert::check(i==key.size(),"wrong move width");
    }
    void read(const string& src,bool proofs){
        ifstream f(src);
        string line;
        while(getline(f,line)){
            auto t=line.find('\t');
            auto k=line.substr(0,t);
            Replay r{{},{}};
            auto b=follow(k,r).board;
            if(proofs){
                cert::check(t!=string::npos,"missing proof");
                auto p=verify(k,line.substr(t+1));
                if(p.win!=bool(b.side)){
                    if(avoid)avoidBoards.insert(cert::identity(b));
                    continue;
                }
                absorb(Sketch(p),0,b);
            }
            path(k,r);
        }
        cert::check(f.eof()&&!f.bad(),"bad source");
    }
    void dags(const string& manifest,const string& dir){
        ifstream f(manifest);
        string line;
        int i=0;
        while(getline(f,line)){
            ++i;
            string k;
            int present;
            istringstream fields(line);
            cert::check(bool(fields>>k>>present)&&(present==1||present==0),"manifest");
            if(!present)continue;
            Replay r{{},{}};
            auto start=follow(k,r);
            ifstream moves(filesystem::path(dir)/(to_string(i)+".dag"));
            cert::check(bool(moves),"missing DAG");
            cert::Replay proof{moves};
            proof.verify(start.board,start.clock);
            path(k,r);
            for(auto& [id,result]:proof.states){
                Position b;
                memcpy(&b,id.data(),sizeof b);
                if(b.side && result.height)add(id,cert::code(result.choice),result.height);
            }
        }
        cert::check(f.eof()&&!f.bad(),"bad manifest");
    }
    // Dijkstra on the explored AND/OR graph. White needs every child.
    // Black takes the first finite result. Cycles without an exit never
    // enter the queue. Costs guide scheduling and have no evidential role.
    void select(Position start){
        using Cost=pair<uint64_t,uint64_t>;
        struct Vertex {
            vector<pair<unsigned,Move>> parents;
            Cost total{0,1};
            unsigned pending=0;
            bool done=false;
        };
        unordered_map<string,unsigned> index;
        vector<Position> boards;
        vector<Vertex> nodes;
        auto id=[&](Position p){
            auto [it,fresh]=index.try_emplace(cert::identity(p),boards.size());
            if(fresh){boards.push_back(p);nodes.emplace_back();}
            return it->second;
        };
        id(start);
        using Item=pair<Cost,unsigned>;
        priority_queue<Item,vector<Item>,greater<Item>> queue;
        for(unsigned i=0;i<boards.size();++i){
            auto b=boards[i];
            auto key=cert::identity(b);
            auto moves=legal(b);
            bool other=false;
            for(auto p:b.squares)if(p && color(p)!=b.side)other=true;
            if(!other || !moves.count){
                if(other==bool(b.side))queue.push({{0,1},i});
                continue;
            }
            if(avoid && avoidBoards.contains(key))continue;
            if(b.side && trusted.contains(key)){queue.push({{0,1},i});continue;}
            auto choices=edges.find(key);
            if(b.side && choices==edges.end()){
                // A flat count can hide hundreds of small endings by
                // stopping at an unsearched, high-material sacrifice.
                unsigned men=0;
                for(auto p:b.squares)men+=bool(p);
                uint64_t price=getenv("JOIN_MATERIAL") ? 1ULL<<min(56u,2*men):1;
                queue.push({{price,1},i});
                continue;
            }
            for(int j=0;j<moves.count;++j){
                Move m=moves.items[j];
                if(b.side && !choices->second.contains(cert::code(m)))continue;
                auto next=id(play(b,m));
                nodes[next].parents.emplace_back(i,m);
                ++nodes[i].pending;
            }
        }
        auto plus=[](uint64_t a,uint64_t b){return min(uint64_t(1)<<60,a+b);};
        while(!queue.empty()){
            auto [cost,i]=queue.top();queue.pop();
            auto& node=nodes[i];
            if(node.done)continue;
            node.done=true;
            for(auto [j,m]:node.parents){
                auto& parent=nodes[j];
                if(parent.done || !parent.pending)continue;
                if(boards[j].side){
                    edges[cert::identity(boards[j])]={cert::code(m)};
                    parent.pending=0;
                }else --parent.pending;
                parent.total.first=plus(parent.total.first,cost.first);
                parent.total.second=plus(parent.total.second,cost.second);
                if(!parent.pending)queue.push({parent.total,j});
            }
        }
        // An explored move leading to a counterexample has no finite
        // continuation. If all proposed moves fail, reopen this decision
        // instead of silently taking the first move in lexical order.
        if(avoid)for(unsigned i=0;i<nodes.size();++i){
            if(nodes[i].done)continue;
            auto b=boards[i];
            if(b.side)edges.erase(cert::identity(b));
        }
    }
    void gap(const string& k,const Position& b,string_view why){
        ++holes;
        Replay prefix{{},{}};
        Start full;
        try{full=follow(k,prefix);}
        catch(const runtime_error& e){
            cout<<k<<'\t'<<"unsafe-prefix"<<'\t'<<e.what()<<'\n';
            return;
        }
        cout<<k<<'\t'<<why<<'\t'<<fen(b,full.clock,full.fullmove)<<'\n';
    }
    void visit(const Position& b,const string& k,unsigned depth){
        auto id=cert::identity(b);
        if(avoid && avoidBoards.contains(id)){gap(k,b,"counterexample");return;}
        if(depth>=512 || active.contains(id)){gap(k,b,"cycle-or-depth");return;}
        if(!seen.insert(id).second)return;
        auto moves=legal(b);
        bool other=false;
        for(auto p:b.squares)if(p && color(p)!=b.side)other=true;
        if(!other || !moves.count){
            if(other!=bool(b.side))gap(k,b,"white-win");
            return;
        }
        if(b.side){
            string choice;
            if(auto it=trusted.find(id);it!=trusted.end())choice=it->second.action;
            else if(auto it=edges.find(id);it!=edges.end())choice=*it->second.begin();
            else {gap(k,b,"missing");return;}
            int j=0;
            while(j<moves.count && cert::code(moves.items[j])!=choice)++j;
            cert::check(j<moves.count,"bad choice");
            moves.items[0]=moves.items[j];
            moves.count=1;
            out<<choice<<'\n';
        }else sort(moves.items,moves.items+moves.count,[](Move a,Move b){return cert::code(a)<cert::code(b);});
        active.insert(id);
        for(int i=0;i<moves.count;++i){
            auto m=moves.items[i];
            visit(play(b,m),k+cert::code(m),depth+1);
        }
        active.erase(id);
    }
};
}
int main(int argc,char** argv)try{
    if(argc==2 && string_view(argv[1])=="--safe"){
        string line;
        while(getline(cin,line)){
            auto k=line.substr(0,line.find('\t'));
            Replay r{{},{}};
            try{follow(k,r);}
            catch(const runtime_error& e){
                string_view msg=e.what();
                if(msg=="prefix repetition" || msg=="prefix draw risk" || msg=="prefix too deep")continue;
                throw;
            }
            cout<<k<<'\n';
        }
        cert::check(cin.eof()&&!cin.bad()&&cout.flush(),"stream");
        return 0;
    }
    if(argc<5 || (argc-5)%2)throw runtime_error("join HISTORY GRAPH PROOFS NEW_DIR [MANIFEST DAG_DIR]...");
    filesystem::path dir=argv[4];
    cert::check(filesystem::create_directory(dir),"directory exists");
    ofstream out(dir/"partial");
    Join j{{},{},{},{},argv[1],out};
    Replay r{{},{}};
    auto start=follow(j.base,r);
    j.read(argv[2],false);
    j.read(argv[3],true);
    for(int i=5;i<argc;i+=2)j.dags(argv[i],argv[i+1]);
    if(getenv("JOIN_SELECT"))j.select(start.board);
    j.visit(start.board,j.base,r.path.size());
    out.close();
    cert::check(bool(out)&&bool(cout.flush()),"output");
    cerr<<"states "<<j.seen.size()<<" gaps "<<j.holes<<'\n';
    if(j.holes)filesystem::remove(dir/"partial");
    else filesystem::rename(dir/"partial",dir/"1.dag");
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
