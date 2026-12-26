// Decisions and probability estimates are intentionally separate.
#include "../neural/oracle.hpp"
#include "../../src/fen.hpp"
#include <iostream>
#include <iomanip>
#include <map>
using namespace anti;
using P = std::array<float,3>;

P probabilities(WDLProbs p) {return {p.win,p.draw,p.loss};}

P undo_weight(P p) {
    p[1]/=3;
    float z=p[0]+p[1]+p[2];
    for(auto& x:p) x/=z;
    return p;
}

int decide(P p,float weight=1) {
    p[1]*=weight;
    return std::max_element(p.begin(),p.end())-p.begin();
}

struct Stats {
    int n=0,hits=0,draws=0,called=0,tp=0;
    double ce=0,brier=0,topbins[10]{},drawbins[10]{};
    void add(P a,int k,int y){
        if(!(std::abs(a[0]+a[1]+a[2]-1)<1e-5f))throw std::runtime_error("bad probability");
        ++n;
        hits+=k==y;
        draws+=y==1;
        called+=k==1;
        tp+=k==1 && y==1;
        ce-=std::log(std::max(a[y],1.e-15f));
        for(int i=0;i<3;++i){
            double d=a[i]-(i==y);
            brier+=d*d;
        }
        int top=decide(a);
        topbins[std::min(9,int(a[top]*10))]+=double(a[top])-(top==y);
        drawbins[std::min(9,int(a[1]*10))]+=double(a[1])-(y==1);
    }
    void print(const std::string& group,const char* method) const {
        double ece=0,dce=0;
        for(auto b:topbins) ece+=std::abs(b);
        for(auto b:drawbins) dce+=std::abs(b);
        std::cout<<group<<','<<method<<','<<n<<','<<hits<<','<<double(hits)/n<<','<<draws<<','
                 <<called<<','<<tp<<','<<double(tp)/std::max(1,called)<<','<<double(tp)/std::max(1,draws)
                 <<','<<2.*tp/std::max(1,called+draws)<<','<<ce/n<<','<<brier/n<<','<<ece/n<<','<<dce/n<<'\n';
    }
};

int main(int argc,char** argv){
    if(argc!=3) throw std::runtime_error("evaluate v3_dir v4_dir");
    std::string old(argv[1]),fresh(argv[2]),mat,fen;
    Oracle rr(old+"/rook-added.txt"),nr(old+"/other-added.txt");
    Oracle rw(fresh+"/rook-draw.txt"),nw(fresh+"/other-draw.txt");
    std::map<std::string,std::array<Stats,5>> groups;
    int split,y;
    while(std::cin>>split>>y>>mat && std::getline(std::cin,fen)){
        if(split!=4 || mat.size()!=7 || y<0 || y>2) throw std::runtime_error("bad six-piece row");
        Board board(parse(fen));
        bool rook=mat.find('R')!=std::string::npos;
        std::string fold=rook?"rook":"other";
        auto base=probabilities((rook?rr:nr).predict(board));
        auto weighted=probabilities((rook?rw:nw).predict(board));
        auto corrected=undo_weight(weighted);
        for(auto& key:{mat,fold,std::string("all")}){
            auto& g=groups[key];
            g[0].add(base,decide(base),y);
            g[1].add(base,decide(base,3),y);
            g[2].add(weighted,decide(weighted),y);
            g[3].add(corrected,decide(weighted),y);
            g[4].add(corrected,decide(corrected),y);
        }
    }
    if(!std::cin.eof() || groups.size()!=24 || groups.at("all")[0].n!=688128)
        throw std::runtime_error("incomplete test");
    std::cout<<"group,method,n,correct,accuracy,draws,called,tp,precision,recall,f1,logloss,brier,ece10,draw_ece10\n";
    std::cout<<std::setprecision(10);
    for(auto& [key,g]:groups){
        g[0].print(key,"v3");
        g[1].print(key,"threshold");
        g[2].print(key,"weighted");
        g[3].print(key,"corrected_cost");
        g[4].print(key,"corrected");
    }
}
