const char* experiment;
#include "trainer.hpp"
#include <map>

int main(int argc,char** argv) {
    if(argc!=3)throw std::runtime_error("fit fold output_dir");
    std::string fold(argv[1]), outdir(argv[2]);
    std::vector<Row> six;
    std::map<std::string,int> classes;
    std::string mat,fen;
    int split,y;
    while(std::cin>>split>>y>>mat && std::getline(std::cin,fen)) {
        if(y<0 || y>2 || split<0 || split>4)throw std::runtime_error("bad input");
        Row r{features(Board(parse(fen))),y};
        if(!split || split==3) rows[0].push_back(r);
        if(split!=4)continue;
        if(mat.size()!=7)throw std::runtime_error("unexpected material");
        ++classes[mat];
        bool test=(mat.find('R')!=std::string::npos)==(fold=="rook");
        (test?rows[4]:six).push_back(r);
    }
    if(!std::cin.eof() || rows[0].size()!=1167360 || classes.size()!=21 ||
       rows[4].size()!=32768*(fold=="rook"?10:11)) throw std::runtime_error("sample mismatch");
    for(auto& [m,n]:classes)if(n!=32768)throw std::runtime_error("unbalanced panel");
    std::cout<<"model,split,rows,correct,accuracy,logloss,brier,ww,wd,wl,dw,dd,dl,lw,ld,ll\n"<<std::setprecision(9);
    auto n=rows[0].size();
    // Match example count and optimizer steps by cycling a shuffled subset of the base.
    std::vector<size_t> ids(n);
    std::iota(ids.begin(),ids.end(),0);
    std::mt19937 control(20261226);
    std::shuffle(ids.begin(),ids.end(),control);
    rows[0].reserve(n+six.size());
    for(size_t i=0;i<six.size();++i) rows[0].push_back(rows[0][ids[i]]);
    for(auto name:{"repeat","added"}) {
        experiment=name;
        if(std::string(name)=="added") std::copy(six.begin(),six.end(),rows[0].begin()+n);
        std::cerr<<fold<<' '<<name<<' '<<rows[0].size()<<'\n';
        auto p=train(false);
        std::ofstream out(outdir+"/"+fold+"-"+name+".txt");
        out<<"antichess-wdl-v1\n"<<std::setprecision(9);
        mapWeights(p,[&](float x){out<<x<<'\n';});
        out.close();
        if(!out)throw std::runtime_error("write failed");
    }
}
