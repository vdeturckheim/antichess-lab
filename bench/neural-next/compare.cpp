#include "../neural/oracle.hpp"
#include "../../src/fen.hpp"
#include <iomanip>
#include <iostream>
#include <map>
using namespace anti;
struct Stats {
    int n=0,correct=0,draws=0,hits=0,high=0,high_hits=0;
    double high_sum=0;
    struct Bin { double sum=0; int hits=0; };
    Bin bins[10]{};
    bool add(WDLProbs p,int y){
        std::array a{p.win,p.draw,p.loss};
        int k=std::max_element(a.begin(),a.end())-a.begin();
        ++n;
        draws+=y==1;
        hits+=y==1 && k==1;
        correct+=k==y;
        auto& bin=bins[std::min(9,int(10*a[k]))];
        bin.sum+=a[k];
        bin.hits+=k==y;
        if(a[k]>=.9f) {
            ++high;
            high_sum+=a[k];
            high_hits+=k==y;
        }
        return k==y;
    }
    void report(const std::string& name,const char* model,int gained,int lost) const {
        double ece=0;
        for(auto bin:bins) ece+=std::abs(bin.sum-bin.hits);
        std::cout<<name<<','<<model<<','<<n<<','<<correct<<','<<draws<<','<<hits
                 <<','<<ece/n<<','<<high<<','<<high_hits<<','<<high_sum
                 <<','<<gained<<','<<lost<<'\n';
    }
};
struct Pair {
    Stats a,b;
    int gained=0,lost=0;
    void add(WDLProbs x,WDLProbs y,int label){
        bool old=a.add(x,label), next=b.add(y,label);
        gained+=next&&!old;
        lost+=old&&!next;
    }
};
int main(int argc,char** argv) {
    if(argc!=3)throw std::runtime_error("compare frozen.txt model.txt");
    Oracle frozen(argv[1]), next(argv[2]);
    std::string mat,fen;
    int split,y;
    std::map<std::string,Pair> groups;
    while(std::cin>>split>>y>>mat && std::getline(std::cin,fen)) {
        if(split!=4 || mat.size()!=7 || y<0 || y>2) throw std::runtime_error("invalid six-piece row");
        auto board=Board(parse(fen));
        auto a=frozen.predict(board), b=next.predict(board);
        groups[mat].add(a,b,y);
        groups["all"].add(a,b,y);
    }
    if(!std::cin.eof()||groups.size()!=13 || groups.at("all").a.n!=12288)
        throw std::runtime_error("incomplete six-piece panel");
    std::cout<<"material,model,rows,correct,draws,draw_hits,ece10,high,high_hits,high_prob_sum,gained,lost\n"<<std::setprecision(10);
    for(auto& [name,p]:groups) {
        p.a.report(name,"frozen",0,0);
        p.b.report(name,"five8192",p.gained,p.lost);
    }
}
