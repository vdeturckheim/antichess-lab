// Minimize distinct open positions one full move beyond a set of roots.
// This is a scheduler. A board ID never substitutes for a verified history.
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#include "cover.hpp"
#include "bench/deterministic/week/gpu/search-key.hpp"
#include <filesystem>
#include <fstream>
using namespace std;
namespace {
void must(bool ok){if(!ok)throw runtime_error("invalid input or output");}
Start parseKey(const string& k){Replay r{{},{}};return follow(k,r);}
struct Plan {
    string key;
    vector<pair<unsigned,string>> missing;
    cover::Items boards;
};
}
int main(int argc,char** argv)try{
    if(argc!=4)throw runtime_error("cover CANDIDATES CHECKED NEW_DIRECTORY");
    ifstream input(argv[1]),proofs(argv[2]);
    must(input.good() && proofs.good());
    map<string,int> verified;
    string line,k,suffix;
    while(getline(proofs,line)){
        int sign;
        istringstream row(line);
        must(bool(row>>k>>sign) && (sign==1 || sign==-1));
        must(verified.emplace(k,sign).first->second==sign);
    }
    must(proofs.eof() && !proofs.bad());
    map<string,set<string>> tasks;
    while(getline(input,line)){
        istringstream row(line);
        must(bool(row>>k>>suffix));
        tasks[k].insert(suffix);
    }
    must(input.eof() && !input.bad() && !tasks.empty());
    map<string,unsigned> ids;
    vector<vector<Plan>> atlas;
    cover::Choices problem;
    unsigned blocked=0,offered=0;
    for(auto& [root,options]:tasks){
        auto board=parseKey(root).board;
        auto legalMoves=legal(board);
        set<string> allowed;
        for(int i=0;i<legalMoves.count;++i)allowed.insert(Replay::uci(legalMoves.items[i]));
        vector<Plan> candidates;
        for(auto& m:options){
            ++offered;
            must(allowed.contains(m));
            Plan plan{root+m,{},{}};
            bool ok=true;
            try{
                auto b=parseKey(plan.key).board;
                auto moves=legal(b);
                bool enemy=false;
                for(auto x:b.squares)if(x && color(x)!=b.side)enemy=true;
                if(!enemy || !moves.count)ok=false; // Leave terminal roots to the verifier.
                for(int i=0;i<moves.count && ok;++i){
                    string child=plan.key+Replay::uci(moves.items[i]);
                    auto t=parseKey(child);
                    must(t.board.side==board.side);
                    if(auto f=verified.find(child);f!=verified.end()){
                        if(f->second<0)ok=false;
                        continue;
                    }
                    auto [it,fresh]=ids.try_emplace(searchKey(t.board),ids.size());
                    plan.missing.emplace_back(it->second,child);
                    plan.boards.push_back(it->second);
                }
            }catch(const runtime_error& e){
                string why=e.what();
                if(why!="prefix repetition" && why!="prefix draw risk" && why!="prefix too deep")throw;
                ok=false;
            }
            if(!ok){++blocked;continue;}
            auto& a=plan.boards;
            sort(a.begin(),a.end());a.erase(unique(a.begin(),a.end()),a.end());
            candidates.push_back(move(plan));
        }
        if(candidates.empty())throw runtime_error("no safe candidate for "+root);
        vector<cover::Items> row;
        for(auto& plan:candidates)row.push_back(plan.boards);
        problem.push_back(move(row));
        atlas.push_back(move(candidates));
    }
    auto res=cover::Solver(problem,ids.size(),5000000).solve();
    filesystem::path dest=argv[3];
    must(filesystem::create_directory(dest));
    for(bool share:{false,true}){
        string label=share?"joint":"independent";
        ofstream plan(dest/(label+".moves")),missing(dest/(label+".open")),work(dest/(label+".work"));
        map<unsigned,set<string>> byBoard;
        for(unsigned i=0;i<atlas.size();++i){
            unsigned j=share?res.pick[i]:0;
            if(!share)for(unsigned a=1;a<atlas[i].size();++a)
                if(problem[i][a].size()<problem[i][j].size())j=a;
            const auto& choice=atlas[i][j];
            plan<<choice.key<<'\n';
            for(auto& [id,path]:choice.missing)byBoard[id].insert(path);
        }
        size_t histories=0;
        for(auto& [id,keys]:byBoard){
            // Try the largest quiet clock first. Every destination needs
            // another replay even if its clock is smaller.
            auto first=*max_element(keys.begin(),keys.end(),[](const auto& x,const auto& y){
                return parseKey(x).clock<parseKey(y).clock;
            });
            work<<first<<'\n';
            for(auto& key:keys)missing<<first<<'\t'<<key<<'\n';
            histories+=keys.size();
        }
        must(bool(plan.flush())&&bool(missing.flush())&&bool(work.flush()));
        must(byBoard.size()==(share?res.joint:res.independent));
        cout<<label<<'\t'<<histories<<'\t'<<byBoard.size()<<'\n';
    }
    cout<<"roots\t"<<tasks.size()<<"\noffered\t"<<offered<<"\nblocked\t"<<blocked
        <<"\nvisits\t"<<res.calls<<"\nexact\t"<<res.exact<<'\n';
    must(bool(cout.flush()));
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
