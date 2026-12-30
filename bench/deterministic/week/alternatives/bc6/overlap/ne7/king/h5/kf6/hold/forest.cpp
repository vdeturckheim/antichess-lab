// Guide several independent White proposals using the same move cache.
// Clear the traversal dictionary every time so each output stands alone.
#define main pilot_finish_main
#include "finish.cpp"
#undef main
int main(int argc,char** argv)try {
    if(argc!=5)throw runtime_error("forest PREFIX PLAN STEPS_PER_ROOT NEW_DIR < histories");
    require(getenv("WDL") && load_tables()>0);
    auto n=number(argv[3],1,1000000000);
    string base=argv[1];
    Search s;
    s.side=0;
    prescribe(s,base,Audit{{},{}}.start(base),argv[2]);
    filesystem::path dir(argv[4]);
    require(filesystem::create_directory(dir));
    unsigned index=0;
    string k;
    while(getline(cin,k)){
        require(k.starts_with(base));
        auto start=Audit{{},{}}.start(k);
        require(!start.board.turn);
        ++index;
        s.marked.clear();
        s.steps=0;
        s.choices=0;
        s.budget=n;
        auto file=dir/(to_string(index)+".partial");
        auto then=chrono::steady_clock::now();
        s.out.open(file);
        require(bool(s.out));
        bool ok=true;
        try{s.write(start.board);}
        catch(const Stop& e){ok=false;cerr<<"stopped "<<index<<" line "<<e.line<<'\n';}
        s.out.close();
        require(bool(s.out));
        if(ok)filesystem::rename(file,dir/(to_string(index)+".dag"));
        auto us=chrono::duration_cast<chrono::microseconds>(chrono::steady_clock::now()-then).count();
        cout<<index<<'\t'<<ok<<'\t'<<s.steps<<'\t'<<s.plans.size()<<'\t'<<s.marked.size()<<'\t'<<s.choices<<'\t'<<us<<'\t'<<k<<endl;
    }
    require(cin.eof() && !cin.bad() && index && cout.flush());
    return 0;
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
