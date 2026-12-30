// Certificate rule. White has one bishop. A surviving Black bishop of
// the other color cannot be taken. Rule out Black stalemate by trying
// every potential set of blockers connected to that bishop.
#pragma once
#include <array>
#include <bit>
#include <cmath>
#include <cstdint>
#include <stdexcept>
#include <string>
namespace guard {
using Mask=std::uint64_t;
inline Mask sq(int i){return Mask(1)<<i;}
inline int shade(int i){return (i%8+i/8)&1;}
struct Test {
    Mask adjacent[128][64]{};
    Test(){
        for(int a=0;a<64;a++)for(int b=0;b<64;b++)if(a!=b){
            int x=std::abs(a%8-b%8),y=std::abs(a/8-b/8);
#ifdef BIT_CHECK
            if(x*x+y*y==1)adjacent['r'][a]|=sq(b);
            if(x*x+y*y==2)adjacent['b'][a]|=sq(b);
            if(x*x+y*y==5)adjacent['n'][a]|=sq(b);
            if(x*x+y*y<=2)adjacent['k'][a]|=sq(b);
#else
            if(x+y==1)adjacent['r'][a]|=sq(b);
            if(x==1&&y==1)adjacent['b'][a]|=sq(b);
            if((x==1&&y==2)||(x==2&&y==1))adjacent['n'][a]|=sq(b);
            if(std::max(x,y)==1)adjacent['k'][a]|=sq(b);
#endif
            adjacent['q'][a]=adjacent['k'][a];
        }
    }
    // required holds destinations that need occupants. strict marks
    // squares where the occupant must be friendly. Unplaced material
    // can be omitted. This overestimates possible stalemates.
    bool frozen(std::string pieces,Mask pawns,int color,Mask black,
                Mask white,Mask required,Mask strict)const{
        if(white&strict)return false;
        Mask left=required&~(black|white);
        if(!left)return true;
        if(std::popcount(left)>int(pieces.size())+std::popcount(pawns)+!white)return false;
#ifdef BIT_CHECK
        int i=63-std::countl_zero(left);
#else
        int i=std::countr_zero(left);
#endif
        const Mask spot=sq(i);
        if(!white && !(spot&strict) && shade(i)==color &&
            frozen(pieces,pawns,color,black,spot,required,strict))return true;
        for(size_t n=0;n<pieces.size();++n){
            Mask next=adjacent[int(pieces[n])][i];
            auto rest=pieces;
            rest.erase(n,1);
            if(frozen(rest,pawns,color,black|spot,white,required|next,strict|next))return true;
        }
        for(Mask mask=pawns;mask;mask&=mask-1){
            int origin=std::countr_zero(mask);
            Mask rest=pawns^sq(origin);
            if(i>=8 && i<=origin && i%8==origin%8 &&
                frozen(pieces,rest,color,black|spot,white,required|(spot>>8),strict))return true;
            // A promotion may have reached any square. A queen and
            // non-royal king have identical adjacent requirements.
            for(char type:std::string("nbrk")){
                Mask next=adjacent[int(type)][i];
                if(frozen(pieces,rest,color,black|spot,white,required|next,strict|next))return true;
            }
        }
        return false;
    }
    bool safe(const std::array<char,64>& pos)const{
        int color=-1;
        Mask pawns=0;
        std::string pieces;
        for(int i=0;i<64;++i){
            char c=pos[i];
            if(!c)continue;
            if(c=='B' && color==-1)color=shade(i);
            else if(c=='p' && i>=8 && i<56)pawns|=sq(i);
            else if(std::string("nbrqk").find(c)!=std::string::npos)pieces+=c;
            else return false;
        }
        if(color<0)return false;
        int bishop=-1;
        for(int i=0;i<64;++i)if(pos[i]=='b' && shade(i)!=color)bishop=i;
        if(bishop<0)return false;
        pieces.erase(pieces.find('b'),1);
        for(int i=0;i<64;++i)if(shade(i)!=color){
            Mask needs=adjacent['b'][i];
            if(frozen(pieces,pawns,color,sq(i),0,needs,needs))return false;
        }
        return true;
    }
};
}
