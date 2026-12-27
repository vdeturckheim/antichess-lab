// Offline overlap statistics for four path/FEN task files. Never use a
// shared key alone to accept a proof or suppress history-sensitive searches.
#include "src/fen.hpp"
#include <array>
#include <bit>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <sstream>
#include <stdexcept>
#include <string>
#include <unordered_map>
using namespace std;

enum class Identity { Fen, Clock, Board };

static string make_identity(const string& fen,Identity level){
    const auto state=anti::parse(fen);
    istringstream in(fen);
    string skip,extra;
    int clock,turn;
    if(!(in>>skip>>skip>>skip>>skip>>clock>>turn)||clock<0||turn<1||(in>>extra))
        throw runtime_error("expected complete FEN");
    if(level==Identity::Fen)return fen;
    string key(reinterpret_cast<const char*>(state.squares),64);
    key.push_back(char(state.side));
    key.push_back(char(state.ep+1));
    if(level==Identity::Clock)key+=to_string(clock);
    return key;
}

static void measure(const char* label,Identity level,char** files){
    // Store the whole identity. Hash collisions cannot create a match.
    unordered_map<string,unsigned> owners;
    size_t rows=0;
    for(unsigned lane=0;lane<4;++lane){
        ifstream in(files[lane]);
        if(!in)throw runtime_error("task input missing");
        string line;
        while(getline(in,line)){
            auto tab=line.find('\t');
            if(tab==string::npos || !tab || line.find('\t',tab+1)!=string::npos)
                throw runtime_error("expected path and FEN");
            auto key=make_identity(line.substr(tab+1),level);
            owners[key]|=1u<<lane;
            ++rows;
        }
        if(!in.eof())throw runtime_error("task input failed");
    }
    size_t memberships=0,shared=0;
    array<array<size_t,4>,4> pairs{};
    for(const auto& [key,mask]:owners){
        memberships+=popcount(mask);
        shared+=popcount(mask)>1;
        for(unsigned i=0;i<4;++i)if(mask&(1u<<i))
            for(unsigned j=i+1;j<4;++j)if(mask&(1u<<j))++pairs[i][j];
    }
    cout<<label<<','<<rows<<','<<memberships<<','<<owners.size()<<','
        <<shared<<','<<memberships-owners.size();
    for(unsigned i=0;i<4;++i)
        for(unsigned j=i+1;j<4;++j)cout<<','<<pairs[i][j];
    cout<<'\n';
}

int main(int argc,char** argv)try{
    if(argc!=5)throw runtime_error("usage: overlap A.tsv B.tsv C.tsv D.tsv");
    cout<<"identity,rows,memberships,unique,shared,redundant,AB,AC,AD,BC,BD,CD\n";
    measure("fen",Identity::Fen,argv+1);
    measure("clock",Identity::Clock,argv+1);
    measure("board",Identity::Board,argv+1);
    return cout.flush()?0:2;
}catch(const exception& e){
    cerr<<e.what()<<'\n';
    return 2;
}
