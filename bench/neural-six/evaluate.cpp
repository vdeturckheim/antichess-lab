#include "../neural/oracle.hpp"
#include "../../src/fen.hpp"
#include <iomanip>
#include <iostream>
#include <map>
#include <set>
using namespace anti;
struct Stats {
    int n=0,hits=0,draw=0,dd=0,high=0,hh=0,gained=0,lost=0;
    double ce=0,brier=0,bins[10]{},highsum=0;
    void add(std::array<float,3> a,int y,bool control) {
        int k=std::max_element(a.begin(),a.end())-a.begin();
        if(!(std::abs(a[0]+a[1]+a[2]-1)<1e-5f))throw std::runtime_error("invalid probability");
        ++n;
        hits+=k==y;
        draw+=y==1;
        dd+=y==1 && k==1;
        gained+=!control && k==y;
        lost+=control && k!=y;
        ce-=std::log(std::max(a[y],1e-15f));
        for(int i=0;i<3;++i) {
            double d=a[i]-(i==y);
            brier+=d*d;
        }
        bins[std::min(9,int(a[k]*10))]+=double(a[k])-(k==y);
        if(a[k]>=.9f) {
            ++high;
            hh+=k==y;
            highsum+=a[k];
        }
    }
    void report(const std::string& g,const char* model)const {
        double ece=0;
        for(auto b:bins)ece+=std::abs(b);
        std::cout<<g<<','<<model<<','<<n<<','<<hits<<','<<double(hits)/n<<','<<draw<<','<<dd
                 <<','<<double(dd)/std::max(1,draw)<<','<<ce/n<<','<<brier/n<<','<<ece/n
                 <<','<<high<<','<<hh<<','<<highsum<<','<<gained<<','<<lost<<'\n';
    }
};
int main(int argc,char** argv){
    if(argc!=3)throw std::runtime_error("evaluate output_dir frozen_model");
    std::string dir(argv[1]),mat,fen;
    Oracle frozen(argv[2]),rr(dir+"/rook-repeat.txt"),ra(dir+"/rook-added.txt"),
           nr(dir+"/other-repeat.txt"),na(dir+"/other-added.txt");
    std::map<std::string,std::array<Stats,3>> groups;
    std::set<std::string> seen;
    int s,y;
    while(std::cin>>s>>y>>mat && std::getline(std::cin,fen)){
        if(s!=4 || mat.size()!=7 || y<0 || y>2 || !seen.insert(fen).second)
            throw std::runtime_error("bad or duplicate six-piece row");
        Board board(parse(fen));
        bool rook=mat.find('R')!=std::string::npos;
        std::string fold=rook?"rook":"other";
        auto probs=[&](const Oracle& m){
            auto a=m.predict(board);
            return std::array{a.win,a.draw,a.loss};
        };
        auto p=probs(rook?rr:nr);
        bool correct=std::max_element(p.begin(),p.end())-p.begin()==y;
        std::array predictions{probs(frozen),p,probs(rook?ra:na)};
        for(auto& group:{mat,fold,std::string("all")})
            for(int i=0;i<3;++i)groups[group][i].add(predictions[i],y,correct);
    }
    if(!std::cin.eof() || groups.size()!=24 || seen.size()!=688128)
        throw std::runtime_error("incomplete panel");
    std::cout<<"group,model,rows,correct,accuracy,draws,draw_hits,draw_recall,logloss,brier,ece10,high,high_hits,high_sum,gained,lost\n"<<std::setprecision(10);
    for(auto& [group,stats]:groups){
        stats[0].report(group,"frozen");
        stats[1].report(group,"repeat");
        stats[2].report(group,"added");
    }
}
