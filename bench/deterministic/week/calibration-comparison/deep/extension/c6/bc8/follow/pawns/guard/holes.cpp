// Count missing White choices in a safety seed above the four-man cutoff.
// This is a graph diagnostic. The full policy still needs both verifiers.
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#include <queue>
#include <unordered_map>

namespace {
using namespace std;
string id(const Position& b) {
    static_assert(sizeof(Position)==66);
    return string(reinterpret_cast<const char*>(&b),sizeof b);
}
}
int main(int argc,char** argv)try{
    using namespace std;
    if(argc!=2)throw runtime_error("usage: holes KEY <plan");
    Replay r{{},{}};
    string_view key=argv[1];
    auto start=follow(key,r).board;
    unordered_map<string,Move> choices;
    for(string line;getline(cin,line);){
        string_view suffix(line);
        if(!suffix.starts_with(key))throw runtime_error("wrong prefix");
        suffix.remove_prefix(key.size());
        Position b=start;
        while(!suffix.empty()){
            auto list=legal(b);
            int i=0;
            while(i<list.count&&!suffix.starts_with(Replay::uci(list.items[i])))++i;
            if(i==list.count)throw runtime_error("illegal suffix");
            Move m=list.items[i];
            if(!b.side)choices[id(b)]=m;
            suffix.remove_prefix(Replay::uci(m).size());
            b=play(b,m);
        }
    }
    if(!cin.eof())throw runtime_error("input error");
    queue<Position> todo;
    unordered_set<string> seen;
    todo.push(start);
    size_t holes=0;
    while(!todo.empty()){
        Position b=todo.front();todo.pop();
        auto tag=id(b);
        if(!seen.insert(tag).second)continue;
        unsigned counts[2]{};
        for(auto p:b.squares)if(p)++counts[color(p)];
        if(!counts[1])throw runtime_error("Black shed all material");
        if(!counts[0]||counts[0]+counts[1]<=4)continue;
        auto list=legal(b);
        if(!list.count){
            if(b.side)throw runtime_error("Black stalemate");
            continue;
        }
        if(b.side){
            for(int i=0;i<list.count;++i)todo.push(play(b,list.items[i]));
        }else if(auto next=choices.find(tag);next!=choices.end()){
            todo.push(play(b,next->second));
        }else ++holes;
    }
    cout<<holes<<'\n';
    return !cout.flush();
}catch(const std::exception& e){std::cerr<<e.what()<<'\n';return 1;}
