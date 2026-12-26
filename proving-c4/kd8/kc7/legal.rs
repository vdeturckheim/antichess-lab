use shakmaty::{CastlingMode,Position,fen::Fen,variant::Antichess,uci::UciMove};
use std::io::{self, BufRead};
fn main() {
 let mut n:u64=0;
 let mut m:u64=0;
 for line in io::stdin().lock().lines() {
    let line=line.unwrap();
    let Some((fen,available))=line.split_once('\t') else {continue;};
    let p:Antichess=fen.parse::<Fen>().unwrap().into_position(CastlingMode::Standard).unwrap_or_else(|e|panic!("{fen}: {e:?}"));
    let mut moves:Vec<String>=p.legal_moves().into_iter().map(|x|UciMove::from_move(x,CastlingMode::Standard).to_string()).collect();
    moves.sort();
    assert_eq!(available.trim(),moves.join(" "),"{fen}");
    m+=moves.len() as u64; n+=1;
 }
 println!("{n} states {m} legal moves");
}
