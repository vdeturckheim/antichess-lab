// Reuse proofs only. Enumerate legal junctions at White 4 and Black 4.
#define REPLAY_SUBTREE
#define OVERLAP_HISTORY
#include "proving-c4/kd8/candidates/prefix.hpp"
#include <unordered_map>

static constexpr string_view base="xc2c4b7b5c4b5d7d6";
struct Fragment { string_view json; int clock; size_t ply; };
static unordered_map<string, vector<Fragment>> archive;
static vector<Fragment> fourth;
static map<string,string_view> shifts;
static map<string,size_t> counts;

// Ignore EP and quiet clock for candidate selection only. Every accepted
// fragment is checked with both fields and the entire destination path.
static string shape(const Position &p){
    string key(reinterpret_cast<const char*>(p.squares),64);
    key.push_back(char(p.side));
    return key;
}
static void collect(const Position &p,string_view json,int clock,
                    const vector<Position>& path,bool win){
    ++counts["source_nodes"];
    if(win==bool(p.side))throw runtime_error("source must prove White");
    Fragment f{json,clock,path.size()};
    if(path.size()==7)fourth.push_back(f);
    // At most four pieces can have been captured before or at 4... .
    if(count_if(p.squares,p.squares+64,[](auto v){return v!=0;})>=28)
        archive[shape(p)].push_back(f);
}
static bool accepts(const Prefix& p,string_view json,bool win){
    Replay r{json};r.path=p.path;
    try{return r.check(p.board,p.clock)==win && r.json.empty();}
    catch(const runtime_error&){return false;}
}
static string edge(const string& move,string_view proof){
    return "{\"move\":\""+move+"\",\"proof\":"+string(proof)+"}";
}
static string parent(bool win,string children){
    return string("{\"outcome\":\"")+(win?"win":"loss")+"\",\"children\":["+children+"]}";
}
static vector<string> moves(const Prefix& p){
    vector<string> u;
    auto l=legal(p.board);
    for(int i=0;i<l.count;++i)u.push_back(Replay::uci(l.items[i]));
    return u;
}
static string_view splice(const Prefix& p){
    ++counts["splice_positions"];
    auto it=archive.find(shape(p.board));
    if(it==archive.end())return {};
    ++counts["splice_layout_matches"];
    for(auto f:it->second){
        if(!accepts(p,f.json,!p.board.side))continue;
        ++counts["splice_valid"];
        if(f.ply!=p.path.size())++counts["splice_ply_changed"];
        if(f.clock!=p.clock)++counts["splice_clock_changed"];
        return f.json;
    }
    return {};
}
int main(int argc,char**argv)try{
    Prefix root{parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1")};
    for(auto m:{"c2c4","b7b5","c4b5","d7d6"})root=root.next(m);
    map<string,Prefix> targets;
    for(auto m:{"b1a3","d1c2","d1a4","a2a3","a2a4","b2b3","b2b4","f2f4","g2g4","b5b6"}){
        auto p=root.next(m);
        for(auto b:moves(p))targets.emplace(string(base)+m+b,p.next(b));
    }
    map<string,string> proofs;
    string k,s;
    while(getline(cin,k,'\t')){
        if(!getline(cin,s)||!targets.contains(k)||!proofs.emplace(k,s).second)
            throw runtime_error("unknown or duplicate source");
    }
    if(!cin.eof()||proofs.empty()||targets.size()!=219)throw runtime_error("invalid input");
    for(auto& [key,proof]:proofs){
        const auto& p=targets.at(key);
        Replay r{proof};r.inspect=collect;r.path=p.path;
        if(!r.check(p.board,p.clock)||!r.json.empty())throw runtime_error("bad source");
    }
    if(fourth.size()!=proofs.size())throw runtime_error("unexpected root");
    map<string,string> improved;
    // Positive control includes the equal proof after b4 a5 and b4 a6.
    for(auto& [key,p]:targets)if(proofs.contains(key)){
        for(auto& [source,proof]:proofs)if(source!=key&&accepts(p,proof,true)){
            ++counts["known_cross_success"];
            auto& best=improved[key];
            if(proof.size()<proofs.at(key).size()&&(best.empty()||proof.size()<best.size()))best=proof;
        }
    }
    for(auto& [key,p]:targets)if(proofs.contains(key)){
        for(auto& a:moves(p)){
            auto q=p.next(a);
            for(auto f:fourth){
                // Source and target moves have identical 4-byte UCI length.
                if(f.json.size()>=proofs.at(key).size()||!accepts(q,f.json,false))continue;
                string test=parent(true,edge(a,f.json));
                auto& best=improved[key];
                if(test.size()<proofs.at(key).size()&&(best.empty()||test.size()<best.size())){
                    if(!accepts(p,test,true))throw runtime_error("bad reduction");
                    best=move(test);
                }
            }
        }
    }
    if(argc>2){
        ofstream results(argv[2]);
        for(auto& [key,json]:improved)if(!json.empty()){
            ++counts["shorter_proofs"];
            results<<key<<'\t'<<json<<'\n';
        }
        results.close();
        if(!results)throw runtime_error("writing reductions");
    }
    for(auto& [key,p]:targets){
        if(proofs.contains(key))continue;
        ++counts["targets"];
        string best;
        auto candidate=[&](string proof,const string& label){
            if(!accepts(p,proof,true))throw runtime_error("failed final replay");
            if(best.empty()||proof.size()<best.size())best=move(proof);
            ++counts[label];
        };
        for(auto& [source,proof]:proofs){
            ++counts["direct_trials"];
            if(accepts(p,proof,true))candidate(proof,"direct_success");
        }
        for(auto& a:moves(p)){
            ++counts["legal_fourths"];
            auto q=p.next(a);
            for(auto f:fourth){
                ++counts["rehead_trials"];
                if(accepts(q,f.json,false))candidate(parent(true,edge(a,f.json)),"rehead_success");
            }
            auto hit=splice(q);
            if(!hit.empty())candidate(parent(true,edge(a,hit)),"splice_after_white");
            string children;
            bool complete=true;
            for(auto& b:moves(q)){
                auto response=splice(q.next(b));
                if(response.empty()){complete=false;continue;}
                shifts.emplace(key+a+b,response);
                if(!children.empty())children+=',';
                children+=edge(b,response);
            }
            if(complete&&!children.empty())
                candidate(parent(true,edge(a,parent(false,children))),"splice_after_black");
        }
        if(!best.empty()){cout<<key<<'\t'<<best<<'\n';++counts["new_targets"];}
    }
    if(argc>1){
        ofstream files(argv[1]);
        for(auto& [path,json]:shifts)files<<path<<'\t'<<json<<'\n';
        files.close();
        if(!files)throw runtime_error("writing fragments");
    }
    counts["fourth_pairs"]=shifts.size();
    counts["sources"]=proofs.size();
    for(auto label:{"direct_success","rehead_success","splice_after_white","splice_after_black",
                    "splice_ply_changed","splice_clock_changed","new_targets"})counts.try_emplace(label,0);
    for(auto& [name,n]:counts)cerr<<name<<','<<n<<'\n';
    return 0;
}catch(const exception& e){cerr<<e.what()<<'\n';return 2;}
