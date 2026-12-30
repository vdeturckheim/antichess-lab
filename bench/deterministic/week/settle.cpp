// Rebuild each assigned third move using only replayed strategy trees.
// Any previously stored counts are ignored. Every unknown is kept.
#define ANTICHESS_COMBINE_LIBRARY
#include "../combine/combine.cpp"
#include "book.hpp"
#include <filesystem>
using namespace std;
namespace {
struct Round {
    ledger::Library lib;
    Store book;
    ofstream gates{"gates.tsv"},roots{"roots.tsv"},reports{"status.tsv"},pieces{"evidence.tsv"};
    map<string,vector<string>> moves;
    vector<string> changes;
    vector<string> &generate(const string &k) {
        Replay prefix{{},{}};
        auto s=follow(k,prefix);
        auto &list=moves[k];
        if(auto w=lib.find(k,s.board)) {
            retain(book,k,{w->sign==1,w->nodes,move(w->json)});
        }
        auto legalMoves=legal(s.board);
        for(int i=0;i<legalMoves.count;++i)
            list.push_back(k+Replay::uci(legalMoves.items[i]));
        return list;
    }
    void assemble(const string& k) {
        if(book.contains(k))return;
        if(auto p=compose(k,book)) {
            retain(book,k,move(*p));changes.push_back(k);
        }
    }
    int value(const string &k)const {
        auto it=book.find(k);return it==book.end()?0:(it->second.win?1:-1);
    }
    void run(string root) {
        auto &answers=generate(root);
        ostringstream pending;
        unsigned white=0,black=0;
        for(const string &k:answers){
            auto &list=generate(k);
            if(!value(k)){
                vector<string> open;
                for(const string &t:list){
                    generate(t);
                    assemble(t);
                    if(!value(t))open.push_back(t);
                }
                assemble(k);
                if(!value(k))for(const string &t:open){
                    Replay h{{},{}};
                    auto s=follow(t,h);
                    pending<<open.size()<<'\t'<<list.size()<<'\t'<<k<<'\t'<<t<<'\t'
                         <<fen(s.board,s.clock,s.fullmove)<<'\n';
                }
            }
            white+=value(k)==1;black+=value(k)==-1;
            report(k);
        }
        assemble(root);
        if(!value(root))gates<<pending.str();
        report(root);
        roots<<root<<'\t'<<value(root)<<'\t'<<answers.size()<<'\t'<<white<<'\t'<<black<<'\t'
             <<answers.size()-white-black<<'\n';
    }
    void report(const string &k) {
        auto sign=value(k);
        reports<<k<<'\t'<<sign<<'\t'<<(sign?book.at(k).nodes:0)<<'\n';
        if(sign)pieces<<k<<'\t'<<book.at(k).json<<'\n';
    }
};
}
int main(int argc,char**argv)try {
    if(argc!=3)throw runtime_error("settle DB ROOTS");
    ifstream in(argv[2]);
    Round r{ledger::Library(argv[1])};
    string line;
    set<string> seen;
    while(getline(in,line)){
        auto k=line.substr(0,line.find('\t'));
        if(!seen.insert(k).second)throw runtime_error("duplicate seed");
        r.run(k);
    }
    if(!in.eof()||seen.empty())throw runtime_error("bad root set");
    for(auto out:{&r.roots,&r.gates,&r.reports,&r.pieces}){
        out->close();if(!*out)throw runtime_error("write failure");
    }
    cerr<<r.lib.hits<<" verified hits, "<<r.changes.size()<<" compositions\n";
}catch(const exception &e){cerr<<e.what()<<'\n';return 2;}
