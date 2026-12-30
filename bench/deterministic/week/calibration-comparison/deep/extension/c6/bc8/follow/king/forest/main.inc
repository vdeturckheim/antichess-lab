int main(int argc,char**argv)try{
    ios::sync_with_stdio(false);cin.tie(nullptr);
    require(argc>=3&&argc%2==1);
    require(getenv("WDL")&&load_tables()>0);
    Search s;
    s.owner=0;
    s.cap=9000000;
    s.graph.reserve(s.cap);
    s.weight=8;
    s.replay.open("/dev/null",ios::binary);
    vector<Board> roots;
    for(int i=1;i<argc;i+=2){
        Audit a{{},{}};
        Board b=a.start(argv[i]).board;
        s.seed(argv[i],b,argv[i+1]);
        roots.push_back(b);
    }
    s.run(roots);
    return !cout.flush();
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
