// Exercise the optional hint lookup without any endgame database.
#define ANTICHESS_JOIN_LIBRARY
#include "join.cpp"
int main(){
    using anti::Position;
    auto test=[](Position donor,Position receiver,string action,bool safe){
        for(int direction=0;direction<2;++direction){
            ostringstream out;
            Join j{{},{},{},{},{},out};
            auto key=cert::identity(donor);
            j.edges[key].insert(action);
            auto expected=safe?action:string{};
            cert::check(j.epHint(receiver)==expected,"edge transfer");
            j.edges.clear();
            j.add(key,action,1);
            cert::check(j.epHint(receiver)==expected,"strategy transfer");
            cert::check(j.epHint(donor).empty(),"self match");
            swap(donor,receiver);
        }
    };
    auto pair=[&](Position p,string move,bool safe){
        auto plain=p;
        plain.ep=-1;
        test(p,plain,move,safe);
    };
    // White can play a7 in either move order. With a pawn on b5 the
    // compulsory capture bxc6 changes the legal set.
    pair(anti::parse("3q1b2/3ppkp1/P7/2p5/8/2N1P3/4N2R/8 w - c6 0 20"),"a6a7",true);
    pair(anti::parse("3q1b2/3ppkp1/P7/1Pp5/8/2N1P3/4N2R/8 w - c6 0 20"),"a6a7",false);
    // An unrelated legal capture must not hide the extra EP option.
    pair(anti::parse("8/8/7p/6P1/4P3/8/8/8 b - e3 0 1"),"h6g5",true);
    pair(anti::parse("8/8/7p/6P1/3pP3/8/8/8 b - e3 0 1"),"h6g5",false);
    auto a=anti::parse("8/8/7p/6P1/2P1P3/8/8/8 b - e3 0 1");
    auto b=a;
    b.ep=18;
    test(a,b,"h6g5",true);
    cout<<"Both colors and both transfer directions passed.\n";
}
