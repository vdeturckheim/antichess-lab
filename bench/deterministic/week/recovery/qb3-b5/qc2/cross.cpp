// Proposal-only transfer between paired full opening histories.
#define ANTICHESS_COMBINE_LIBRARY
#include "bench/deterministic/combine/combine.cpp"
using namespace std;
namespace {
#include "bench/deterministic/week/parallel/adapt.hpp"
vector<string> roots(string file) {
    ifstream in(file);
    vector<string> out;
    string key;
    while(in>>key){
        Replay r{{},{}};
        if(follow(key,r).board.side!=1)throw runtime_error("expected Black root");
        out.push_back(key);
    }
    if(!in.eof()||out.size()!=4)throw runtime_error("need four keys");
    return out;
}
}
int main(int argc,char**argv)try{
    if(argc!=4)throw runtime_error("usage: cross source-roots target-roots report.tsv <source.tsv");
    auto src=roots(argv[1]),dst=roots(argv[2]);
    ofstream stats(argv[3]);
    Store accepted;
    string row;
    while(getline(cin,row)){
        auto tab=row.find('\t');
        if(tab==string::npos)throw runtime_error("bad proof row");
        auto key=row.substr(0,tab);
        auto donor=verify(key,row.substr(tab+1));
        for(unsigned n=0;n<src.size();n++)if(key.starts_with(src[n])){
            auto suffix=key.substr(src[n].size());
            auto target=dst[n]+suffix;
            string status="invalid";
            Replay path{{},{}};
            Start b;
            bool legal=true;
            try{b=follow(target,path);}
            catch(const runtime_error&){legal=false;}
            if(legal){
                optional<Proof> result;
                try{result=verify(target,donor.json);}
                catch(const runtime_error&){}
                if(result)status="literal";
                else{
                    Sketch s(donor);
                    status="rejected";
                    if(s.tryTarget(b.board)){
                        try{result=verify(target,move(s.output));}
                        catch(const runtime_error&){}
                        if(result)status="rewritten";
                    }
                }
                if(result){
                    if(result->win!=donor.win)throw runtime_error("changed outcome");
                    retain(accepted,target,move(*result));
                }
            }
            stats<<n+1<<'\t'<<key<<'\t'<<target<<'\t'<<status<<'\n';
        }
    }
    for(const auto& [k,p]:accepted)cout<<k<<'\t'<<p.json<<'\n';
    if(!cin.eof()||cin.bad()||!cout.flush()||!stats.flush())throw runtime_error("I/O failed");
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
