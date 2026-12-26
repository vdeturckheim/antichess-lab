#pragma once
// One-sided cutoff for White-targeted DFPN. It cannot prove a Black win.
// The root is an opening descendant. The inventory bound is checked even
// for synthetic input before using any material-dependent result.
#include "../../src/board.hpp"
#include <bit>
namespace guard {
using namespace anti;
constexpr std::uint64_t dark=0xaa55aa55aa55aa55ULL;
inline unsigned files(Bits x) {
  x|=x>>32;
  x|=x>>16;
  return (x|(x>>8))&255;
}
inline unsigned reverse(unsigned x) {
  x=((x&0x55)<<1)|((x>>1)&0x55);
  x=((x&0x33)<<2)|((x>>2)&0x33);
  return ((x&15)<<4)|(x>>4);
}
inline bool blocked(const Board &b) {
  Bits them=b.side[1], us=b.side[0], bishops=b.pieces[Bishop];
  if(!(them&bishops) || (them&(them-1)))return false;
  Bits opposite=(them&dark)?~dark:dark;
  if(!(us&bishops&opposite))return false;
  int n=std::popcount(us);
  if(n>16)return false;
  Bits pawns=us&b.pieces[Pawn];
  if(!pawns)return true;
  unsigned mask=files(pawns);
  if(!(them&dark))mask=reverse(mask);
  if(mask&66)return false;
  if((mask&160)==160)return n<4;
  if(n<8)return true;
  if((mask&13)==13)return false;
  // The remaining exclusions need the eight-pawn inventory constraint.
  int count=std::popcount(pawns);
  int spent=count;
  auto add=[&](Bits bits,int gratis) {
    int charge=std::popcount(bits&us)-gratis;
    if(charge>0)spent+=charge;
  };
  add(bishops&dark,1); add(bishops&~dark,1);
  add(b.pieces[Knight],2); add(b.pieces[Rook],2);
  add(b.pieces[King],1); add(b.pieces[Queen],1);
  if(spent>8)return false;
  return (mask&53)!=53 || n<12+(count==std::popcount(mask));
}
inline std::uint64_t cuts=0;
}
