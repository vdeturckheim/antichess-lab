// Read the week repair graph and materialize the selected partial policy.
// As in repair, a target decision needs one child. At an opponent decision
// every legal child must be known or lead to an explicitly unresolved leaf.
// Retain no SQL IDs, hints or aggregate signs in the portable sample.
#include "repair.inc"
#include <set>

int main(int argc,char **argv) try {
    if(argc!=5) throw runtime_error("freeze SNAPSHOT_DB HISTORY GRAPH NEW_OUTPUT");
    filesystem::path dir=argv[4];
    if(!filesystem::create_directory(dir))throw runtime_error("need new output");
    Repair r{{},argv[2],1,ledger::Library(argv[1])};
    auto& top=r.touch(r.root);
    ifstream in(argv[3]);
    if(!in)throw runtime_error("missing graph");
    string line;
    while(getline(in,line)) {
        string key,junk;unsigned n;
        istringstream row(line);
        if(!(row>>key>>n)||(row>>junk))throw runtime_error("bad journal");
        auto& p=r.touch(key);
        p.tried=max(p.tried,n);
    }
    if(!in.eof()||in.bad())throw runtime_error("truncated journal");
    r.next(0);
    ofstream book(dir/"support.tsv"),unresolved(dir/"gaps"),spine(dir/"paths");
    set<const Part*> gaps(r.gaps.begin(),r.gaps.end());
    vector<const Part*> todo{&top};
    size_t leaves=0;
    for(size_t i=0;i<todo.size();++i) {
        auto& p=*todo[i];
        spine<<p.path<<'\t'<<p.tried<<'\n';
        if(p.unsafe)throw runtime_error("draw-risk edge cannot be transplanted");
        if(p.sign) {
            if(&p!=&top && (p.sign!=1 || !p.targetTurn))throw runtime_error("unexpected sibling side");
            if(p.size>2000000)throw runtime_error("subtree too large");
            ostringstream s;
            r.write(s,p);
            book<<p.path<<'\t'<<s.view()<<'\n';
            ++leaves;
        }else if(gaps.erase(&p)){
            unresolved<<p.path<<'\n';
        }else if(p.targetTurn) {
            if(!p.choice)throw runtime_error("no nominated move");
            todo.push_back(p.choice);
        }else{
            if(p.children.size()!=p.legalCount)throw runtime_error("incomplete siblings");
            todo.insert(todo.end(),p.children.begin(),p.children.end());
        }
    }
    book.close();unresolved.close();spine.close();
    if(!gaps.empty()||!book||!spine||!unresolved)throw runtime_error("incomplete export");
    cout<<r.graph.size()<<'\t'<<todo.size()<<'\t'<<leaves<<'\t'<<r.gaps.size()<<'\n';
} catch(const exception &e){cerr<<e.what()<<'\n';return 1;}
