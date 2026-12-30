#pragma once
#include <algorithm>
#include <cstdint>
#include <map>
#include <numeric>
#include <set>
#include <stdexcept>
#include <tuple>
#include <vector>

// Each decision needs one option. Its listed work items are all mandatory.
// Reusing an item only reduces the proposed search queue. No result is
// assumed to transfer between the different histories that requested it.
namespace cover {
using Items = std::vector<unsigned>;
using Choices = std::vector<std::vector<Items>>;
struct Result {
    Items pick;
    unsigned independent=0, joint=0;
    uint64_t calls=0;
    bool exact=true;
};

inline unsigned count(const Choices& problem, const Items& pick) {
    std::set<unsigned> seen;
    for(unsigned i=0;i<pick.size();++i)
        for(auto b:problem.at(i).at(pick[i])) seen.insert(b);
    return seen.size();
}

class Solver {
    const Choices& p;
    uint64_t budget;
    Result result;
    Items users, used, trial, component;
    std::vector<Items> incident;
    unsigned best=0;
    static constexpr uint64_t unit=1000000;

    void visit(unsigned level,unsigned cost) {
        if(cost>=best || !result.exact)return;
        if(level==component.size()){
            best=cost;
            for(auto i:component)result.pick[i]=trial[i];
            return;
        }
        if(result.calls==budget){result.exact=false;return;}
        ++result.calls;
        // An uncovered board can be needed by at most users[b] remaining
        // decisions. Charging each consumer 1/users[b] (rounded down)
        // cannot overestimate the eventual number of new boards.
        uint64_t bound=uint64_t(cost)*unit;
        for(unsigned k=level;k<component.size();++k){
            uint64_t floor=UINT64_MAX;
            for(const auto& opt:p[component[k]]){
                uint64_t price=0;
                for(unsigned b:opt)if(!used[b])price+=unit/users[b];
                floor=std::min(floor,price);
            }
            bound+=floor;
            if(bound>uint64_t(best-1)*unit)return;
        }
        auto i=component[level];
        std::vector<std::pair<uint64_t,unsigned>> order;
        for(unsigned j=0;j<p[i].size();++j){
            uint64_t price=0;
            for(unsigned b:p[i][j])if(!used[b])price+=unit/users[b];
            order.emplace_back(price,j);
        }
        std::sort(order.begin(),order.end());
        for(auto b:incident[i])--users[b];
        for(auto [price,j]:order){
            trial[i]=j;
            unsigned next=cost;
            for(auto b:p[i][j])if(used[b]++==0)++next;
            visit(level+1,next);
            for(auto b:p[i][j])--used[b];
            if(!result.exact)break;
        }
        for(auto b:incident[i])++users[b];
    }
public:
    Solver(const Choices& problem,unsigned boards,uint64_t limit):
        p(problem),budget(limit),users(boards),used(boards),trial(p.size()),incident(p.size()){}
    Result solve(){
        result={};
        std::fill(users.begin(),users.end(),0);
        std::vector<Items> roots(users.size());
        for(unsigned i=0;i<p.size();++i){
            if(p[i].empty())throw std::runtime_error("empty choice");
            unsigned cheapest=0;
            std::set<unsigned> all;
            for(unsigned j=0;j<p[i].size();++j){
                const auto& v=p[i][j];
                if(v.size()<p[i][cheapest].size())cheapest=j;
                if(!std::is_sorted(v.begin(),v.end()) ||
                   std::adjacent_find(v.begin(),v.end())!=v.end())
                    throw std::runtime_error("expected sorted unique items");
                all.insert(v.begin(),v.end());
            }
            result.pick.push_back(cheapest);
            incident[i].assign(all.begin(),all.end());
            for(auto b:all){++users.at(b);roots[b].push_back(i);}
        }
        result.independent=count(p,result.pick);
        Items found(p.size());
        for(unsigned i=0;i<p.size();++i){
            if(found[i])continue;
            component={i};found[i]=1;
            std::set<unsigned> initial;
            for(unsigned k=0;k<component.size();++k){
                auto r=component[k];
                for(auto b:p[r][result.pick[r]])initial.insert(b);
                for(auto b:incident[r])for(auto z:roots[b])
                    if(!found[z]){found[z]=1;component.push_back(z);}
            }
            if(component.size()>512)throw std::runtime_error("component too deep");
            std::stable_sort(component.begin(),component.end(),[&](auto l,auto r){
                return p[l].size()<p[r].size();
            });
            best=initial.size();
            visit(0,0);
        }
        result.joint=count(p,result.pick);
        return result;
    }
};
} // namespace cover
