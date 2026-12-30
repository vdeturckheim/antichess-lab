int main(int argc,char**argv)try{
    ios::sync_with_stdio(false);cin.tie(nullptr);
    require(argc>=3&&argc%2==1);
    require(!getenv("HINT_KEY")&&!getenv("HINT_MOVES"));
    require(getenv("WDL")&&load_tables()>0);
    Search s;
    s.owner=0;
    auto limit=getenv("BULK_CAP");
    s.cap=limit?stoull(limit):47000000;
    s.graph.reserve(s.cap);
    s.weight=8;
    auto prior=getenv("BULK_PREFIX");
    s.replay.open(prior?prior:"/dev/null",ios::binary);
    require(bool(s.replay));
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
