// Bounded per-stem selection for adaptive.sh. All views live in immutable buffers.
#include <algorithm>
#include <charconv>
#include <cmath>
#include <cstdio>
#include <fstream>
#include <iostream>
#include <string>
#include <unordered_map>
#include <unordered_set>
#include <vector>
using namespace std;
using View=string_view;
string readAll(const char* name){
    ifstream in(name,ios::binary|ios::ate);
    if(!in)throw runtime_error(name);
    string s(in.tellg(),'\0');
    in.seekg(0);
    if(!in.read(s.data(),s.size()))throw runtime_error(name);
    return s;
}
View field(View& s,char sep){
    auto n=s.find(sep);
    if(n==View::npos)throw runtime_error("incomplete row");
    auto v=s.substr(0,n);
    s.remove_prefix(n+1);
    return v;
}
unsigned num(View s){
    unsigned x;
    auto r=from_chars(s.data(),s.data()+s.size(),x);
    if(r.ec!=errc{}||r.ptr!=s.data()+s.size())throw runtime_error("integer");
    return x;
}
struct Estimate {double sum=0;unsigned visits=0;};
struct Pick {
    double weight;
    string printed;
    View stem,row;
    // GNU sort -n breaks numeric ties with the full line in the C locale.
    bool operator<(const Pick& b)const{
        if(weight!=b.weight)return weight<b.weight;
        if(printed!=b.printed)return printed<b.printed;
        if(stem!=b.stem)return stem<b.stem;
        return row<b.row;
    }
};
int main(int argc,char**argv)try{
    if(argc!=7)throw runtime_error("rank WIDTH TURN LIMIT estimates source jitter");
    auto width=num(argv[1]),turn=num(argv[2]),limit=num(argv[3]);
    if(!limit||!width)return 2;
    auto est=readAll(argv[4]),src=readAll(argv[5]),randoms=readAll(argv[6]);
    unordered_map<View,Estimate> stats;
    stats.reserve(est.size()/80);
    View rows=est;
    while(!rows.empty()){
        auto line=field(rows,'\n');
        auto key=field(line,' ');
        auto pn=num(field(line,' ')),dn=num(field(line,' '));
        field(line,' ');
        if(line=="0" && pn && dn && pn<1000000000 && dn<1000000000){
            auto& e=stats[key];
            e.sum+=log(double(pn)/dn);
            ++e.visits;
        }
    }
    unordered_set<View> seen;
    seen.reserve(src.size()/100);
    unordered_map<View,vector<Pick>> groups;
    rows=src;
    View jitter=randoms;
    while(!rows.empty()){
        auto line=field(rows,'\n'),fen=line;
        auto key=field(fen,'\t');
        if(!seen.emplace(fen).second)continue;
        auto stem=key.substr(0,width);
        auto it=stats.find(key);
        Estimate e=it==stats.end()?Estimate{}:it->second;
        double score=e.visits?e.sum/e.visits:0;
        if(fen.find(" b ")!=View::npos)score=-score;
        auto sample=field(jitter,'\n');
        double u;
        auto r=from_chars(sample.data(),sample.data()+sample.size(),u);
        if(r.ec!=errc{}||r.ptr!=sample.end()||!(u>=0 && u<1))throw runtime_error("jitter");
        double w=(key.size()-stem.size())*0.40+e.visits*0.55+2*u;
        if(turn%3==0)w-=score*0.65;
        if(turn%3==1)w+=score*0.65;
        if(turn%3==2)w-=sqrt(score*score)*0.65;
        auto& heap=groups[stem];
        // Avoid formatting candidates clearly above the six-digit cutoff.
        if(heap.size()==limit && w>=0.001 && w<1e5 && w>heap.front().weight+0.1)continue;
        char buf[48];
        auto end=to_chars(buf,buf+sizeof buf,w,chars_format::general,6);
        if(end.ec!=errc{})throw runtime_error("weight");
        double numeric;
        // sort -n reads only the mantissa of scientific notation.
        if(from_chars(buf,end.ptr,numeric,chars_format::fixed).ec!=errc{})return 2;
        Pick p{numeric,string(buf,end.ptr),stem,line};
        if(heap.size()==limit){
            if(!(p<heap.front()))continue;
            pop_heap(heap.begin(),heap.end());
            heap.pop_back();
        }
        heap.push_back(move(p));
        push_heap(heap.begin(),heap.end());
    }
    vector<pair<size_t,Pick>> result;
    for(auto& [key,v]:groups){
        sort_heap(v.begin(),v.end());
        for(size_t i=0;i<v.size();++i)result.emplace_back(i,move(v[i]));
    }
    auto n=min<size_t>(limit,result.size());
    partial_sort(result.begin(),result.begin()+n,result.end());
    for(size_t i=0;i<n;++i)cout<<result[i].second.row<<'\n';
    return cout.flush()?0:2;
}catch(const exception& e){cerr<<"rank: "<<e.what()<<'\n';return 2;}
