// Estimate the probability that a longer search will produce a replayable
// certificate. A score can reorder work but never changes a game's value.
#include <algorithm>
#include <array>
#include <cmath>
#include <iostream>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>
using X = std::array<double, 8>;
struct Trial {
  std::string group, id;
  int success;
  X x;
};
double dot(const X &w, const X &v) {
  double s=0;
  for(size_t i=0;i<w.size();++i) s+=w[i]*v[i];
  return s;
}
struct Model {
  X mean{}, scale{}, weight{};
  X normalize(X a) const {
    for(size_t j=1;j<a.size();++j) a[j]=(a[j]-mean[j])/scale[j];
    return a;
  }
  double predict(const X &a) const {
    return 1/(1+std::exp(-dot(weight,normalize(a))));
  }
  explicit Model(const std::vector<Trial> &train) {
    if(train.empty()) throw std::runtime_error("no training rows");
    for(auto &r:train)
      for(size_t j=1;j<mean.size();++j) mean[j]+=r.x[j]/train.size();
    for(auto &r:train)
      for(size_t j=1;j<mean.size();++j)
        scale[j]+=std::pow(r.x[j]-mean[j],2)/train.size();
    for(auto &v:scale) v=std::max(0.0001,std::sqrt(v));
    for(int step=0;step<600;++step) {
      X g{};
      for(auto &r:train) {
        auto a=normalize(r.x);
        double err=predict(r.x)-r.success;
        for(size_t j=0;j<g.size();++j) g[j]+=err*a[j]/train.size();
      }
      for(size_t j=0;j<g.size();++j)
        weight[j]-=0.2*(g[j]+(j?0.04*weight[j]:0));
    }
  }
};
int main() {
  std::vector<Trial> rows;
  std::vector<std::string> groups;
  std::string line;
  std::getline(std::cin,line);
  while(std::getline(std::cin,line)) {
    std::replace(line.begin(),line.end(),',',' ');
    std::istringstream in(line);
    Trial r;
    double expanded,used,generated,hits,pn,dn,cut,visits;
    if(!(in>>r.group>>r.id>>expanded>>used>>generated>>hits>>pn>>dn>>cut
         >>visits>>r.success) || expanded<=0 || used<=0 || r.success < -1 ||
         r.success>1) throw std::runtime_error("bad trial");
    r.x={1,std::log1p(pn),std::log1p(dn),generated/expanded,hits/used,
         std::log1p(cut),visits/used,expanded/used};
    rows.push_back(r);
    if(std::find(groups.begin(),groups.end(),r.group)==groups.end())
      groups.push_back(r.group);
  }
  std::cout<<"group,id,score,success,pn\n";
  for(auto &held:groups) {
    std::vector<Trial> train;
    for(auto &r:rows)
      if(r.group!=held && r.success>=0) train.push_back(r);
    Model fit(train);
    for(auto &r:rows) if(r.group==held)
      std::cout<<held<<','<<r.id<<','<<fit.predict(r.x)<<','<<r.success
               <<','<<std::llround(std::expm1(r.x[1]))<<'\n';
  }
}
