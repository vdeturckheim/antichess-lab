#!/usr/bin/env bash
set -euo pipefail
cd bench/pawn/masks
awk -f gallery.awk push.csv >examples.md
cat >examples.html <<'HTML'
<!doctype html><html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Five promotions | Antichess Lab</title>
<style>
*{box-sizing:border-box}body{margin:0;background:#f4f2eb;color:#172c34;font:16px/1.5 system-ui,sans-serif}
main{max-width:990px;margin:5vh auto;padding:20px}h1{font:clamp(30px,5vw,55px) Georgia,serif;margin:.25em 0}
small{font-weight:bold;letter-spacing:.14em;color:#256453}section{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr);gap:5%;margin-top:28px}
#board{display:grid;grid-template-columns:repeat(8,1fr);aspect-ratio:1;box-shadow:0 4px 15px #102c3420;align-self:start;container-type:inline-size}
#board span{display:grid;place-items:center;background:#fcf7e4;font:10cqw/1 "DejaVu Sans","Apple Symbols",serif}
#board .dark{background:#86aaa1}button{font:inherit;font-weight:600;background:transparent;color:inherit;border-radius:8px;border:1px solid;padding:.6em .8em;cursor:pointer}
#options{display:flex;gap:6px;flex-wrap:wrap}button[aria-pressed=true]{color:#fff;background:#165144}
#choice{font:26px Georgia,serif;margin:18px 0 6px}#results{display:flex;gap:.7em;flex-wrap:wrap}b{color:#165144}
code{display:block;background:white;padding:12px;overflow-wrap:anywhere;user-select:all}
@media(max-width:680px){section{display:flex;flex-direction:column;gap:24px}#board{width:100%;max-width:410px}}
</style><main>
<small>ANTICHESS LAB &nbsp; / &nbsp; 32 POSITIONS</small>
<h1>Which promotions win?</h1>
Select exactly the pieces you want to win for Black. Each combination has a diagram with the fewest possible pawnless White pieces. Black has one pawn and must promote without capturing.
<section><div id="board" aria-label="White at bottom"></div><div>
<div id="options"></div><div aria-live="polite">
<div id="choice"></div><div id="results"></div><p id="count"></p><code id="fen"></code></div>
<p>White's first rank is at the bottom. Both kings move as ordinary pieces. Outcomes assume no move clock. The alternatives can lose or draw.</p>
<button id="next">Next example →</button></div></section>
<script>
const rows=[
HTML
awk -F' *[|] *' 'NR>2{print "[\"" $2 "\"," $3 ",\"" $4 "\",\"" $5 "\"," $6 "],"}' examples.md >>examples.html
cat >>examples.html <<'HTML'
]
const el=id=>document.getElementById(id), names=['Knight','Bishop','Rook','Queen','King']
let pick=9
const buttons=names.map((name,i)=>{
 const button=document.createElement('button')
 button.textContent=name
 button.onclick=()=>{pick^=1<<i;show()}
 el('options').append(button)
 return button
})
function show(){
 const [abbr,n,result,fen,total]=rows[pick]
 buttons.forEach((b,i)=>b.setAttribute('aria-pressed',String(!!(pick>>i&1))))
 el('choice').textContent=abbr==='-'?'No winning choice':abbr+' win'+(abbr.length===1?'s':'')
 el('results').textContent=[...result].map((c,i)=>'NBRQK'[i]+' '+({W:'win',L:'loss',D:'draw'})[c]).join(' · ')
 el('fen').textContent=fen
 el('count').textContent='Minimum opposition: '+n+' White '+(n===1?'piece':'pieces')+'. '+total.toLocaleString('en')+' diagrams realize this winning set at that minimum.'
 const board=el('board')
 board.replaceChildren()
 const cells=fen.split(' ')[0].replaceAll('/','').replace(/[1-8]/g,n=>' '.repeat(+n))
 Array.from(cells).forEach((c,i)=>{
   const sq=document.createElement('span')
   sq.className=(i+Math.floor(i/8))%2?'dark':''
   sq.textContent=({p:'♟',N:'♘',B:'♗',R:'♖',Q:'♕',K:'♔'})[c]||' '
   board.append(sq)
 })
}
el('next').onclick=()=>{pick=(pick+1)%32;show()}
show()
</script></main></html>
HTML
