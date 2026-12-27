#define LEAF_GUIDE
#include "src/proof.hpp"
#include "../cache/index.hpp"
using namespace anti;
extern "C" size_t load_tables();
extern "C" int probe(const uint8_t *,int,int);
thread_local size_t probes=0,found=0,biased=0;
int hint(const Board& b){
    uint8_t squares[64]{};
    for(int k=1;k<=6;k++){
        Bits mask=b.pieces[k];
        while(mask){
            int i=low(mask);
            squares[i]=k | (b.side[1]&bit(i)?8:0);
            mask&=mask-1;
        }
    }
    ++probes;
    int value=probe(squares,b.turn,b.ep);
    found+=value!=0;
    return value;
}
void guide(const Board& b,Node* kids,int count){
    if(hint(b)!=1)return;
    for(int i=0;i<count;i++){
        if(hint(b.after(kids[i].move))!=-1)continue;
        swap(kids[0],kids[i]);
        for(int j=1;j<count;j++)kids[j].disproof=64;
        ++biased;
        return;
    }
}
int main(int argc,char**argv){
    if(argc!=4)throw runtime_error("solve baseline|guide budget output-prefix");
    const bool guided=string(argv[1])=="guide";
    const unsigned budget=stoul(argv[2]);
    if(!guided&&string(argv[1])!="baseline")throw runtime_error("mode");
    string prefix=argv[3];
    auto t=chrono::steady_clock::now();
    if(guided)cerr<<"tables "<<load_tables()<<endl;
    ofstream journal(prefix+".tsv"),scores(prefix+".csv");
    size_t total=0,solved=0,rejected=0,calls=0,hits=0,priors=0,nodes=0,work=0;
    vector<string> batch;
    string line;
    while(getline(cin,line))batch.push_back(line);
    total=batch.size();
    if(!total)throw runtime_error("empty input");
    #pragma omp parallel reduction(+:solved,rejected,calls,hits,priors,nodes,work)
    {
        Dfpn engine;
        if(guided)engine.guide=guide;
        #pragma omp for schedule(dynamic,16)
        for(size_t i=0;i<total;i++){
            auto tab=batch[i].find('\t');
            auto key=batch[i].substr(0,tab),fen=batch[i].substr(tab+1);
            auto p=parse(fen);
            int clock=halfmove(fen),sign=0;
            probes=found=biased=0;
            engine.solve<true>(Board(p),budget,1);
            calls+=probes;hits+=found;priors+=biased;
            auto expanded=engine.workers.empty()?0:engine.workers[0].expanded;
            work+=expanded;
            string tree;
            if(engine.storage[0].solved()){
                Verifier verifier{{engine.storage.get(),min(budget,engine.used.load())}};
                ostringstream stream;
                try{
                    verifier.check(0,p,clock,stream);
                    tree=move(stream).str();
                    Replay replay{tree};
                    sign=replay.check(p,clock)?1:-1;
                    if(!replay.json.empty())throw runtime_error("trailing");
                    ++solved;nodes+=replay.nodes;
                }catch(const DrawRisk&){++rejected;}
            }
            #pragma omp critical
            {
                if(sign)journal<<key<<'\t'<<tree<<'\n';
                scores<<key<<','<<sign<<','<<expanded<<','<<probes<<','<<found<<','<<biased<<'\n';
            }
        }
    }
    journal.close();scores.close();
    if(!journal||!scores)throw runtime_error("output");
    double secs=chrono::duration<double>(chrono::steady_clock::now()-t).count();
    cout<<argv[1]<<','<<budget<<','<<total<<','<<solved<<','<<rejected<<','<<work<<','<<nodes
        <<','<<calls<<','<<hits<<','<<priors<<','<<secs<<endl;
}
