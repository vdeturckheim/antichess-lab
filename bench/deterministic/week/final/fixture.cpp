// Exercise the production pipeline on a complete, smaller branch of
// 3.d3. This program alone can choose an anchor other than the d6 split.
#define ANTICHESS_FINAL_LIBRARY
#include "assemble.cpp"
using namespace strategy;

template<typename F>
void reject(string_view label,F trial,string_view reason={}) {
    try {trial();}
    catch(const exception& e) {
        if(reason.empty() || string_view(e.what()).contains(reason)) return;
        throw runtime_error(string(label)+" failed unexpectedly: "+e.what());
    }
    throw runtime_error("accepted invalid "+string(label));
}

void rules() {
    Start ep{parse("8/8/8/8/3pP3/8/5P2/8 b - e3 0 1"),0,1};
    const string playEp="d4e3\n";
    require(dag(ep,{},playEp).expanded==3,"en passant control");
    reject("oversize DAG token",[&]{dag(ep,{},string(8192,'x'));},"invalid DAG");
    reject("trailing DAG",[&]{dag(ep,{},playEp+playEp);},"trailing");
    Start promote{parse("8/8/8/8/8/8/p1N5/8 b - - 0 1"),0,1};
    for(char piece:string("nbrqk"))
        require(dag(promote,{},string("a2a1")+piece+"\n").expanded==3,"promotion");
    reject("missing promotion",[&]{dag(promote,{},"a2a1\n");},"illegal Black move");
    auto cleared=ep;
    cleared.board.ep=-1;
    reject("expired EP",[&]{dag(cleared,{},playEp);},"illegal Black move");
    reject("mandatory EP",[&]{dag(ep,{},"d4d3\n");},"illegal Black move");
    reject("EP prefix return",[&]{dag(ep,{cleared.board},playEp);},"revisits prefix");
    auto after=play(ep.board,legal(ep.board).items[0]);
    reject("deeper prefix return",[&]{dag(ep,{after},playEp);},"revisits prefix");
    ep.clock=99;
    reject("quiet clock",[&]{dag(ep,{},playEp);},"root clock");
    reject("DAG cycle",[]{
        Start cycle{parse("7r/8/8/8/8/8/8/K7 b - - 0 1"),0,1};
        dag(cycle,{},"h8h7\nh7h8\n");
    },"cycle");
    reject("prefix cycle",[]{Replay r{{},{}};follow("xg1f3g8f6f3g1f6g8",r);},"repetition");
    reject("quiet instead of en passant",[]{
        Replay r{{},{}};follow("xc2c4b7b5c4b5d7d6a2a3a7a5b5b6",r);
    },"illegal");
    reject("empty nonterminal JSON",[]{
        replay("xc2c4b7b5c4b5d7d6a2a3","json",
               R"({"outcome":"loss","children":[]})");
    });
}

// Descend a genuine White strategy until White has a forced move.
// The sole Black-to-move proof is valid, but cannot certify a Black win.
void refutation() {
    ifstream file("white.json");
    string data;
    require(bool(getline(file,data)),"missing White strategy");
    string key="xc2c4e7e5";
    Replay check{data,{}};
    auto start=follow(key,check);
    require(check.check(start.board,start.clock) && check.json.empty(),"White control");
    string_view text=data;
    for(;;) {
        Replay history{{},{}};
        auto p=follow(key,history).board;
        auto options=legal(p);
        require(options.count && !text.starts_with("{\"outcome\":\"win\",\"children\":[]}"),
                "no forced White turn");
        auto a=text.find("\"move\":\"");
        require(a!=text.npos,"no move in control");
        text.remove_prefix(a+8);
        auto end=text.find('"');
        string child=key+string(text.substr(0,end));
        auto b=text.find("\"proof\":");
        require(b!=text.npos,"missing child in control");
        text.remove_prefix(b+8);
        if(!p.side && options.count==1) {
            auto plan=branch(key,1);
            Replay sub{text,{}};
            auto root=follow(child,sub);
            require(!sub.check(root.board,root.clock),"expected a Black loss");
            fs::create_directory("refuted");
            ofstream("refuted/"+child+".json")<<text.substr(0,text.size()-sub.json.size());
            auto files=inspect(plan,"refuted");
            auto result=report(plan,files);
            require(result.covered==1 && result.white==1,"misclassified White proof");
            reject("White proof as Black win",[&]{build(plan,files,"wrong");},"refuted by White");
            require(!fs::exists("wrong"),"published refutation");
            return;
        }
        key=child;
    }
}

// The fixture is derived from 125 expanded nodes in the checked-in corpus.
// Serialize selected descendants as a mix of compact DAG and JSON arms.
vector<Move> edges(const cert::Replay& graph,Position p) {
    auto& entry=graph.states.at(cert::identity(p));
    if(!entry.height) return {};
    if(p.side) return {entry.choice};
    auto moves=legal(p);
    vector<Move> result(moves.items,moves.items+moves.count);
    sort(result.begin(),result.end(),[](Move a,Move b){return cert::code(a)<cert::code(b);});
    return result;
}

void findBranch(const cert::Replay& graph,Position p,const string& key,
                string& best,Count& largest) {
    auto options=edges(graph,p);
    auto size=graph.states.at(cert::identity(p)).size;
    if(!p.side && options.size()>1 && largest<size) {
        largest=size;
        best=key;
    }
    for(auto m:options) findBranch(graph,play(p,m),key+cert::code(m),best,largest);
}

void write(const cert::Replay& graph,Position p,ostream& out,bool json,
           unordered_set<string>& seen) {
    if(!json && !seen.insert(cert::identity(p)).second) return;
    if(json) out<<"{\"outcome\":\""<<(p.side?"win":"loss")<<"\",\"children\":[";
    bool first=true;
    for(auto m:edges(graph,p)) {
        if(json) {
            if(!first) out<<',';
            out<<"{\"move\":\""<<cert::code(m)<<"\",\"proof\":";
        } else if(p.side) out<<cert::code(m)<<'\n';
        write(graph,play(p,m),out,json,seen);
        if(json) out<<'}';
        first=false;
    }
    if(json) out<<"]}";
}

int main(int argc,char** argv) try {
    require(argc==2,"fixture LEGACY_DIRECTORY");
    rules();
    refutation();
    string seed="xc2c4b7b5c4b5d7d6d2d3";
    ifstream in(fs::path(argv[1])/(seed+".dag"));
    Replay history{{},{}};
    auto start=follow(seed,history);
    cert::Replay graph{in,{},{}};
    require(graph.verify(start.board,start.clock).size==125,"legacy d3 size");
    Count expected=0;
    string key;
    findBranch(graph,start.board,seed,key,expected);
    require(expected>1,"no branching node");
    auto plan=branch(key,1);
    fs::create_directory("arms");
    int count=0;
    for(auto& child:plan.arms) {
        Replay r{{},{}};
        bool json=(count++%2)==0;
        ofstream file("arms/"+child+(json?".json":".dag"));
        unordered_set<string> seen;
        write(graph,follow(child,r).board,file,json,seen);
        require(bool(file.flush()),"fixture write");
    }
    auto files=inspect(plan,"arms");
    auto results=build(plan,files,"small.bundle");
    require(results.total+1==expected,"incorrect expanded size");
    require(verify(plan,"small.bundle").rows.str()==results.rows.str(),"bundle mismatch");
    reject("smaller bundle as opening",[]{verify(opening(),"small.bundle");},"incorrect route");
    reject("overwrite",[&]{build(plan,files,"small.bundle");});
    fs::copy_file("small.bundle","short");
    fs::resize_file("short",fs::file_size("short")-1);
    reject("truncated bundle",[&]{verify(plan,"short");});
    fs::copy_file("small.bundle","extra");
    ofstream("extra",ios::app)<<'!';
    reject("trailing bytes",[&]{verify(plan,"extra");},"trailing");
    fs::copy_file("small.bundle","swapped");
    {
        fstream rewrite("swapped",ios::binary|ios::in|ios::out);
        rewrite.seekp(plan.header().size()+1);
        rewrite<<plan.arms.back();
    }
    reject("wrong arm order",[&]{verify(plan,"swapped");},"missing arm");
    auto first=files.begin()->second;
    {
        ifstream payload(first.path);
        ofstream("proofs.tsv")<<plan.arms.front()<<'\t'<<payload.rdbuf()<<'\n';
    }
    reject("duplicate book entry",[&]{inspect(plan,"arms","proofs.tsv");},"duplicate arm");
    fs::remove(first.path);
    auto mixed=inspect(plan,"arms","proofs.tsv");
    auto fromBook=build(plan,mixed,"book.bundle");
    require(fromBook.rows.str()==results.rows.str(),"book replay mismatch");
    ofstream(first.path)<<"{}";
    reject("corrupt arm",[&]{build(plan,files,"failed");});
    require(!fs::exists("failed"),"published a corrupt strategy");
    ofstream("arms/"+plan.arms.front()+".dag")<<"bad";
    reject("duplicate arm",[&]{inspect(plan,"arms");},"duplicate");
    files.erase(files.begin());
    reject("missing arm",[&]{build(plan,files,"incomplete");},"missing arms");
    require(!fs::exists("incomplete"),"published incomplete strategy");
    cout<<"fixture "<<key<<" covered "<<plan.arms.size()<<" moves, "
        <<decimal(expected)<<" expanded nodes\n";
    return 0;
} catch(const exception& e) {cerr<<e.what()<<'\n';return 1;}
