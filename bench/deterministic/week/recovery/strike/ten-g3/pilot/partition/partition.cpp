// Split a pilot's proposed strategy across workers. A plan may omit
// transposed subtrees. Missing history prefixes become jobs, never wins.
#define ANTICHESS_BITS_LIBRARY
#include "../../../../../shortcut/bits.cpp"
#include <charconv>
#include <fstream>
#include <tuple>
using namespace std;
namespace {
unsigned parseNum(string_view s, unsigned cap) {
    unsigned value=0;
    auto r=from_chars(s.data(),s.data()+s.size(),value);
    require(r.ec==errc{} && r.ptr==s.data()+s.size() && value>=1 && value<=cap);
    return value;
}
struct Job {string key; int sign; size_t mass;};
struct Partition {
    vector<string> paths;
    vector<Job> jobs;
    int side;
    unsigned cap;
    size_t visited=0;
    void walk(const string& key, State s, size_t lo, size_t hi, unsigned depth) {
        require(++visited<=4000000);
        bool ours=s.board.turn==side;
        auto work=[&](){jobs.push_back({key,ours?1:-1,hi-lo});};
        if(depth>=64 || hi==lo || paths[lo]==key || (ours && depth && hi-lo<=cap))return work();
        auto legal=s.moves();
        if(legal.empty())return work();
        size_t offset=lo, count=0;
        // A promotion consumes five characters. Select the actual move
        // rather than taking a fixed-size substring of the history.
        sort(legal.begin(),legal.end(),[](Move a,Move b){return uci(a)<uci(b);});
        for(auto m:legal){
            string child=key+uci(m);
            size_t begin=offset;
            while(offset<hi && paths[offset].starts_with(child))++offset;
            if(!ours || offset!=begin) {
                ++count;
                walk(child,s.after(m),begin,offset,depth+1);
            }
        }
        require(offset==hi && (!ours||count==1));
    }
};
}
int main(int argc, char**argv) try {
    if(argc!=5)throw runtime_error("usage: partition ROOT white|black LINE_LIMIT WORKERS <PLAN");
    string key=argv[1],side=argv[2],line;
    require(side=="white" || side=="black");
    Partition task{{},{},side=="black",parseNum(argv[3],100000000)};
    unsigned workers=parseNum(argv[4],256);
    while(getline(cin,line)){
        require(line.starts_with(key) && line.size()<=2561 && task.paths.size()<4000000);
        task.paths.push_back(line);
    }
    require(cin.eof() && !cin.bad() && !task.paths.empty());
    sort(task.paths.begin(),task.paths.end());
    require(adjacent_find(task.paths.begin(),task.paths.end())==task.paths.end());
    Audit a{{},{}};
    task.walk(key,a.start(key),0,task.paths.size(),0);
    sort(task.jobs.begin(),task.jobs.end(),[](auto& a,auto& b){
        return a.mass!=b.mass ? a.mass>b.mass : a.key<b.key;
    });
    vector<size_t> load(workers);
    for(auto& j:task.jobs){
        auto i=min_element(load.begin(),load.end());
        *i+=max<size_t>(j.mass,1);
        cout<<(i-load.begin())<<'\t'<<j.key<<'\t'<<j.sign<<'\t'<<j.mass<<'\n';
    }
    require(bool(cout.flush()));
    return 0;
} catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
