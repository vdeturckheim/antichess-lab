// Synthetic material tests exercise both causes of Black victory.
#include "material.hpp"
int main(){
    guard::Test test;
    std::array<char,64> p{};
    p[0]='b';p[1]='B';                       // opposite colors
    if(!test.safe(p))return 1;
    p[9]='p';                                // a1 bishop, b2 pawn, b1 White
    if(test.safe(p))return 2;
    p={};
    p[6]='b';p[7]='r';p[13]=p[15]='p';p[5]='B';
    if(test.safe(p))return 3;                // Black immobile on g1/h1/f2/h2
    p={};
    p[0]='b';p[2]='B';
    if(test.safe(p))return 4;                // White can capture this color
    p[1]='B';
    if(test.safe(p))return 5;                // not a single White bishop
}
