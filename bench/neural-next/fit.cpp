// Trainer definitions are shared with bench/neural by run.sh.
const char* experiment;
#include "trainer.hpp"
#include <map>

int main(int argc,char** argv) {
    if (argc!=3) throw std::runtime_error("fit output_dir frozen.txt");
    int split,y;
    std::string mat,fen;
    std::map<std::string,int> classes;
    std::vector<Row> first;
    while (std::cin>>split>>y>>mat && std::getline(std::cin,fen)) {
        Board b(parse(fen));
        if(split<0 || split>4 || y<0 || y>2) throw std::runtime_error("bad training row");
        if(split==4) speed.push_back(b);
        rows[split].push_back({features(b),y});
        if(split==3 && ++classes[mat]<=512) first.push_back(rows[3].back());
    }
    if(!std::cin.eof() || rows[0].size()!=331776 || rows[1].size()!=13824 ||
       rows[2].size()!=41472 || rows[3].size()!=835584 || rows[4].size()!=12288 ||
       classes.size()!=102 || first.size()!=52224) throw std::runtime_error("unexpected sample size");
    auto extra=std::move(rows[3]);
    rows[3].clear();
    std::cout<<"model,split,rows,correct,accuracy,logloss,brier,ww,wd,wl,dw,dd,dl,lw,ld,ll\n"<<std::setprecision(8);
    Oracle frozen(argv[2]);
    Metrics ref;
    for(size_t i=0;i<speed.size();++i) ref.add(rows[4][i].y,frozen.predict(speed[i]));
    ref.report("frozen",4);

    auto original=rows[0].size();
    auto fit=[&](const char* name) {
        std::cerr<<name<<' '<<rows[0].size()<<'\n';
        experiment=name;
        return train(false);
    };
    for(size_t i=0;i<extra.size();++i) {
        auto r=rows[0][i%original];
        rows[0].push_back(r);
    }
    fit("repeated");
    rows[0].resize(original);
    rows[0].insert(rows[0].end(),first.begin(),first.end());
    fit("five512");
    rows[0].resize(original);
    rows[0].insert(rows[0].end(),extra.begin(),extra.end());
    auto p=fit("five8192");
    std::ofstream out(std::string(argv[1])+"/model.txt");
    out<<"antichess-wdl-v1\n"<<std::setprecision(9);
    mapWeights(p,[&](float x){out<<x<<'\n';});
    out.close();
    if(!out)throw std::runtime_error("model write failed");
}
