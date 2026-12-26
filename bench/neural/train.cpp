#include "oracle.hpp"
#include "../../src/fen.hpp"
#include <chrono>
#include <iomanip>
#include <iostream>
#include <numeric>
#include <random>
#include <vector>
using namespace anti;
using namespace anti::neural;
using Clock = std::chrono::steady_clock;
struct Row { Features x; int y; };
std::array<std::vector<Row>,5> rows;
std::vector<Board> speed;
std::mt19937 rng;
std::array<float,3> values(WDLProbs p) { return {p.win, p.draw, p.loss}; }
struct Metrics {
    int n=0, hits=0, conf[3][3]{};
    double ce=0, brier=0;
    void add(int label, WDLProbs p) {
        auto a=values(p);
        int guess=std::max_element(a.begin(),a.end())-a.begin();
        ++n;
        ++conf[label][guess];
        hits += guess == label;
        ce -= std::log(std::max(a[label],1.e-15f));
        for(int k=0;k<3;++k) {
            double e=a[k]-(k==label); brier+=e*e;
        }
    }
    void report(const char* name, int split) {
        std::cout<<name<<','<<split<<','<<n<<','<<hits<<','<<double(hits)/n<<','<<ce/n<<','<<brier/n;
        for(auto& r:conf) for(auto v:r) std::cout<<','<<v;
        std::cout<<std::endl;
    }
};
void measure(const char* name, auto eval) {
    for(int s=1;s<=4;++s) {
        if(rows[s].empty())continue;
        Metrics m;
        for(auto& row:rows[s]) m.add(row.y,eval(row.x));
        m.report(name,s);
    }
}
void gradient(Parameters& g, const Parameters& p, const Features& x,int y) {
    float h[hidden], dh[hidden]{};
    auto d=values(forward(p,x,h));
    d[y]-=1;
    for(int k=0;k<3;++k) {
        g.c[k]+=d[k];
        for(int j=0;j<hidden;++j) {
            g.v[k][j]+=h[j]*d[k];
            dh[j]+=p.v[k][j]*d[k];
        }
    }
    for(int j=0;j<hidden;++j) {
        if(!h[j]) dh[j]=0;
        g.b[j]+=dh[j];
    }
    for(int i=0;i<input;++i) {
        if(!x[i])continue;
        for(int j=0;j<hidden;++j)g.w[i][j]+=dh[j]*x[i];
    }
}
struct Adam {
    Parameters m{},v{};
    float beta1=1,beta2=1;
    void step(Parameters& p,Parameters& g,float lr,int batch) {
        beta1*=0.9f; beta2*=0.999f;
        float adjust=lr*std::sqrt(1-beta2)/(1-beta1);
        auto update=[&](float& w,float& a,float& b,float x) {
            x/=batch;
            a=.9f*a+.1f*x;
            b=.999f*b+.001f*x*x;
            w-=adjust*a/(std::sqrt(b)+1.e-8f);
        };
        for(int i=0;i<input;++i)
            for(int j=0;j<hidden;++j)update(p.w[i][j],m.w[i][j],v.w[i][j],g.w[i][j]);
        for(int j=0;j<hidden;++j)update(p.b[j],m.b[j],v.b[j],g.b[j]);
        for(int k=0;k<3;++k){
            update(p.c[k],m.c[k],v.c[k],g.c[k]);
            for(int j=0;j<hidden;++j)update(p.v[k][j],m.v[k][j],v.v[k][j],g.v[k][j]);
        }
    }
};
Features selected(Features x,bool material) {
    if(material)std::fill(x.begin()+16,x.end(),0.f);
    return x;
}
Parameters train(bool material) {
    rng.seed(20261225);
    auto start=Clock::now();
    Parameters p;
    std::uniform_real_distribution<float> init(-.25f,.25f);
    mapWeights(p,[&](float& w){w=init(rng);});
    Adam opt;
    std::vector<size_t> ids(rows[0].size());
    std::iota(ids.begin(),ids.end(),0);
    constexpr int batch=256;
    for(int e=0;e<16;++e){
        std::shuffle(ids.begin(),ids.end(),rng);
        for(size_t i=0;i<ids.size();i+=batch){
            Parameters grad;
            size_t end=std::min(i+batch,ids.size());
            for(size_t j=i;j<end;++j) {
                auto& row=rows[0][ids[j]];
                gradient(grad,p,selected(row.x,material),row.y);
            }
            opt.step(p,grad,e<10?.003f:.001f,end-i);
        }
        std::cerr<<(material?"material":"full")<<" epoch "<<e+1<<' '<<std::chrono::duration<double>(Clock::now()-start).count()<<" s\n";
    }
    measure(material?"material":"full",[&](const Features& x) {
        float h[hidden];return forward(p,selected(x,material),h);
    });
    return p;
}
int main(int argc,char** argv) {
    if(argc!=2)throw std::runtime_error("train model.txt <samples.tsv");
    int split,y;std::string mat,fen;
    int counts[3]{};
    while(std::cin>>split>>y>>mat && std::getline(std::cin,fen)) {
        Board b(parse(fen));
        if(split<0 || split>4 || y<0 || y>2) throw std::runtime_error("bad training row");
        if(!split)++counts[y];
        if(split==3)speed.push_back(b);
        rows[split].push_back({features(b),y});
    }
    if(!std::cin.eof()||rows[0].size()!=331776||rows[1].size()!=13824||rows[2].size()!=41472||rows[3].size()!=52224||(!rows[4].empty()&&rows[4].size()!=12288))
        throw std::runtime_error("unexpected sample size");
    std::cout<<"model,split,rows,correct,accuracy,logloss,brier,ww,wd,wl,dw,dd,dl,lw,ld,ll\n"<<std::setprecision(8);
    measure("prior",[&](const Features&) {
        float n=rows[0].size();return WDLProbs{counts[0]/n,counts[1]/n,counts[2]/n};
    });
    auto p=train(false);
    {
        std::ofstream out(argv[1]);
        out<<"antichess-wdl-v1\n"<<std::setprecision(9);
        mapWeights(p,[&](float x){out<<x<<'\n';});
        out.close();
        if(!out)throw std::runtime_error("model write failed");
    }
    Oracle model(argv[1]);
    float h[hidden];
    for(auto& b:speed) {
        auto saved=values(model.predict(b));
        if(saved!=values(forward(p,features(b),h)))throw std::runtime_error("round trip changed prediction");
    }
    double acc=0;
    for(int i=0;i<5;++i){
        auto a=Clock::now();
        for(auto& b:speed)acc+=model.predict(b).win;
        std::cerr<<"mean ns/prediction "<<std::chrono::duration<double,std::nano>(Clock::now()-a).count()/speed.size()<<'\n';
    }
    std::cerr<<"checksum "<<acc<<'\n';
    train(true);
}
