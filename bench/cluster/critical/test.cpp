#define main rank_cli
#include "bench/c4gpu/early/rank.cpp"
#undef main
#include "bench/c4gpu/early/perflab/cascade.hpp"
#include "src/leaf_key.hpp"
#include "src/fen.hpp"
#include <cassert>
using namespace anti;
int main(){
    Cascade c;
    c.open={{"x",2},{"xa2a3",1},{"xa2a3b7b6",3}};
    assert(c.depth("xa2a3b7b6a7a8k",false)==3);
    assert(c.depth("xa2a3b7b6a7a8k",true)==0);
    assert(c.depth("xa2a3b7b6",true)==2);
    assert(c.depth("xa2a3b7b6",false)==1);
    assert(c.depth("xa2a3c7c6a4a5",false)==0);
    auto p=parse("8/8/8/3Pp3/8/8/PK6/7k w - e6 0 1");
    auto k=leafKey(Board(p));
    p.ep=-1;
    assert(k!=leafKey(Board(p)));
    k=leafKey(Board(p));
    p.squares[8]+=8;
    assert(k!=leafKey(Board(p)));
    p.squares[8]-=8;
    p.squares[9]=Knight;
    assert(k!=leafKey(Board(p)));
}
