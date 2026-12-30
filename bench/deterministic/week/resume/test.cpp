#include "continuation.hpp"
#include <array>
#include <cassert>
struct Node {
    std::string key="x";
    int sign=0;
    bool tested=false,blocked=false;
    unsigned visits=12,count=3,effort=0;
    double pn=2.5,dn=3.5;
    void estimate(unsigned p,unsigned d,unsigned e){tested=true;pn=p;dn=d;effort=e;}
};
int main() {
    using continuation::Checkpoint;
    std::string board(34,'\0'),other(34,'\0');
    other[32]=1;
    setenv("RESUME_DB","progress.db",1);
    setenv("BUDGETS","32000",1);
    Node origin;
    {
        Checkpoint s;
        s.open();
        assert(!s.reuse(origin,board));
        s.remember(origin.key,3,14,99,32000);
        Node overlap=origin;overlap.visits=8;overlap.pn=1;
        s.finish(std::array{overlap,origin,overlap});
    }
    {
        Checkpoint s;
        s.open();
        Node restored;restored.count=0;
        s.restore(restored);
        assert(restored.tested && restored.visits==6 && restored.sign==0 &&
               restored.pn==2.5 && restored.dn==3.5 && restored.count==0);
        assert(s.reuse(restored,board));
        assert(restored.pn==3 && restored.dn==14 && restored.effort==99 && !restored.sign);
        Node solved;solved.sign=-1;
        s.restore(solved);
        assert(!solved.tested && solved.sign==-1);
        assert(!s.reuse(restored,other));
    }
    setenv("BUDGETS","64000,128000",1);
    {
        Checkpoint s;
        s.open();
        assert(!s.reuse(origin,board));
        s.remember(origin.key,5,18,42,64000);
        // Simulate cancellation by destroying the uncommitted session.
    }
    {
        Checkpoint s;
        s.open();
        assert(!s.reuse(origin,board));
        s.remember(origin.key,5,18,42,64000);
        s.finish(std::array{origin});
    }
    {
        Checkpoint s;
        s.open();
        assert(s.reuse(origin,board));
        assert(origin.pn==5 && origin.dn==18 && !origin.sign);
    }
}
