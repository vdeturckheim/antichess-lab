// One unresolved node sufficient for a seed result, given current graph signs.
// All legal siblings are checked by exact FEN at every universal node.
// Proposed schedules only. Full opening replay is required after reconstruction.
#define main expand_main
#include "bench/frontier/expand.cpp"
#undef main
#include <algorithm>
#include <charconv>
#include <fstream>
#include <unordered_map>
#include <unordered_set>
using namespace std;
using V=string_view;
struct Node {V key;int sign,cost;};
static int number(V v){
    int n;
    auto [p,e]=from_chars(v.data(),v.data()+v.size(),n);
    if(e!=errc{}||p!=v.data()+v.size())throw runtime_error("bad number");
    return n;
}
static V field(V& row,char c='\t'){
    size_t end=row.find(c);
    if(end==V::npos)throw runtime_error("incomplete row");
    V part=row.substr(0,end);row.remove_prefix(end+1);return part;
}
int main(int argc,char** argv)try{
    if(argc!=3)throw runtime_error("seed latest.tsv seed.tsv");
    ifstream in(argv[1],ios::ate|ios::binary);
    if(!in)throw runtime_error("status unavailable");
    string text(in.tellg(),'\0');
    in.seekg(0);
    if(!in.read(text.data(),text.size()))throw runtime_error("status truncated");
    unordered_map<V,Node> graph;
    graph.reserve(text.size()/170);
    V rows=text;
    while(!rows.empty()){
        V r=field(rows,'\n'),key=field(r);
        int sign=number(field(r));field(r);field(r);
        int cost=number(field(r));field(r);
        if(r.empty()||key.empty()||sign>1||sign< -1)throw runtime_error("bad row");
        auto [it,fresh]=graph.emplace(r,Node{key,sign,cost});
        if(!fresh&&it->second.sign!=sign)throw runtime_error("mixed signs");
    }
    ifstream seeds(argv[2]);
    string root,f;
    int count=0;
    using Item=decltype(graph)::const_iterator;
    while(getline(seeds,root,'\t')){
        if(!getline(seeds,f))throw runtime_error("short seed");
        Item first=graph.find(f);
        if(first==graph.end())throw runtime_error("seed absent");
        if(first->second.sign)continue;
        for(int target:{1,-1}){
            unordered_set<V> visited,output;
            auto descend=[&](auto&& self,Item parent,int sign,const string& path,long long extra)->void{
                if(!visited.insert(parent->first).second||path.size()>216)return;
                string fen0(parent->first),ignore;
                int quiet,full;
                if(!(istringstream(fen0)>>ignore>>ignore>>ignore>>ignore>>quiet>>full))
                    throw runtime_error("bad FEN");
                auto board=parse(fen0);
                auto moves=legal(board);
                vector<pair<Item,string>> unknown;
                int unresolved=0;
                ++extra; // parent node
                for(int i=0;i<moves.count;++i){
                    auto m=moves.items[i];
                    int q=kind(board.squares[m.from])==Pawn||board.squares[m.to]?0:quiet+1;
                    Item it=graph.find(fen(play(board,m),q,full+board.side));
                    if(it!=graph.end() && it->second.sign==1){
                        if(sign==-1)extra+=it->second.cost;
                        continue;
                    }
                    // A solved mover loss would already win this parent.
                    // Such a parent is ineligible for an unresolved trial.
                    if(it!=graph.end() && it->second.sign==-1)return;
                    ++unresolved;
                    if(it==graph.end())continue;
                    string uci=square(m.from)+square(m.to);
                    if(m.promotion)uci+=" pnbrqk"[m.promotion];
                    unknown.emplace_back(it,path+uci);
                }
                if(sign==-1 && unresolved!=1)return;
                for(auto& [it,key]:unknown){
                    if(it->second.key.size()<=216 && key.size()<=216 &&
                       ((moves.count>1&&unresolved==1)||getenv("ALL_REACH")) &&
                       output.insert(it->first).second){
                        cout<<it->second.key<<'\t'<<it->first<<'\t'<<-sign<<'\t'<<root
                            <<'\t'<<target<<'\t'<<key;
                        if(getenv("REACH_COST"))cout<<'\t'<<extra;
                        cout<<'\n';
                        ++count;
                    }
                    self(self,it,-sign,key,extra);
                }
            };
            descend(descend,first,target,root,0);
        }
    }
    if(!seeds.eof())throw runtime_error("bad seed file");
    cerr<<"one-result rows "<<count<<'\n';
    return 0;
}catch(const exception& e){cerr<<e.what()<<'\n';return 2;}
