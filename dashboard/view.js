const $=id=>document.getElementById(id), fmt=x=>x.toLocaleString('en-US'), now=()=>Math.floor(Date.now()/1000), abc='ABCD';
let nodes=[],range=60,history=[],paused=false,end=0;
const clock=t=>new Date(t*1000).toLocaleTimeString([], {hour:'2-digit',minute:'2-digit',hour12:false});
function time(){
 $('clock').textContent=new Date().toLocaleTimeString();
 let t=Math.max(0,1798586309-now());
 $('left').textContent=[Math.floor(t/3600),Math.floor(t/60)%60,t%60].map(x=>String(x).padStart(2,'0')).join(':');
}
time();setInterval(time,1000);
function chart(pointer){
 const canvas=$('plot'),w=canvas.clientWidth,h=canvas.clientHeight,ctx=canvas.getContext('2d');
 canvas.width=w*2;canvas.height=h*2;ctx.scale(2,2);
 if(!history.length)return;
 const a=history.slice(-range),max=Math.max(20,Math.ceil(Math.max(...a.map(x=>x[0]))/20)*20);
 const X=i=>32+(w-54)*i/(a.length-1),Y=v=>h-23-(h-37)*v/max;
 ctx.font='10px Menlo, monospace';ctx.textAlign='right';
 for(let i=0;i<=4;i++){
   const v=max*i/4,y=Y(v);ctx.fillStyle='#94a7bc';ctx.fillText(v,25,y+3);
   ctx.fillStyle='#26323e';ctx.fillRect(32,y,w-54,1);
 }
 ctx.fillStyle='#94a7bc';ctx.textAlign='center';
 for(let i=0;i<5;i++){let j=Math.round(i*(range-1)/4);ctx.fillText(clock(end-(range-1-j)*60),X(j),h-5)}
 for(const k of [1,2,0]){
   const c=['#eff4f9','#68e4bb','#90adff'][k];ctx.lineWidth=k?1.8:2.25;ctx.strokeStyle=c;ctx.beginPath();
   a.forEach((r,i)=>ctx.lineTo(X(i),Y(r[k])));ctx.stroke();
   if(!k){ctx.lineTo(X(range-1),Y(0));ctx.lineTo(X(0),Y(0));ctx.closePath();let g=ctx.createLinearGradient(0,10,0,h);g.addColorStop(0,'#a4d7ff29');g.addColorStop(1,'#a4d7ff00');ctx.fillStyle=g;ctx.fill()}
   ctx.fillStyle=c;ctx.beginPath();ctx.arc(X(range-1),Y(a.at(-1)[k]),3,0,7);ctx.fill()
 }
 $('tip').hidden=pointer==null;
 if(pointer!=null){
   let j=Math.max(0,Math.min(range-1,Math.round((pointer-32)/(w-54)*(range-1))));
   ctx.fillStyle='#acbacc';ctx.fillRect(X(j),12,1,h-35);
   $('tip').style.left=Math.max(0,Math.min(w-150,X(j)+7))+'px';
   $('tip').innerHTML=clock(end-(range-1-j)*60)+'<br>'+a[j].map((v,i)=>['All','Kd8','d6'][i]+' '+v.toFixed(2)+' M/s').join('<br>');
 }
}
$('plot').onpointermove=e=>chart(e.offsetX);$('plot').onpointerleave=()=>chart();
onresize=()=>chart();
document.querySelectorAll('[data-range]').forEach(b=>b.onclick=()=>{range=+b.dataset.range;document.querySelector('.on').classList.remove('on');b.classList.add('on');chart()});
const glyph={K:'♚',Q:'♛',R:'♜',B:'♝',N:'♞',P:'♟'};
function render(v){
 let [s,m,ply]=v.frames[v.index],ctx=v.ctx;
 for(let i=0;i<64;i++){
   let x=i%8,y=i>>3,sq='abcdefgh'[x]+(8-y),dark=(x+y)%2;
   ctx.fillStyle=(m.slice(0,2)==sq||m.slice(2,4)==sq)?(v.key==='d6'?'#a9baff':'#7de6b9'):dark?'#607d8b':'#c1d3d5';
   ctx.fillRect(x*72,y*72,72,72);
   let p=s[i];if(p!=='.'){
     let white=p===p.toUpperCase();
     ctx.font='60px "Apple Symbols","Arial Unicode MS",serif';ctx.textAlign='center';
     ctx.lineWidth=white?3:1;ctx.strokeStyle=white?'#1a2835':'#0a141e';ctx.fillStyle=white?'#fffdf4':'#101b27';
     let g=glyph[p.toUpperCase()]+'\ufe0e';ctx.strokeText(g,x*72+36,y*72+56);ctx.fillText(g,x*72+36,y*72+56);
   }
   ctx.font='bold 11px Menlo';ctx.fillStyle=dark?'#edf5f9':'#314957';ctx.textAlign='left';
   if(!x)ctx.fillText(sq[1],2,y*72+12);if(y===7)ctx.fillText(sq[0],x*72+63,574)
 }
 v.el.querySelector('.move').textContent=m?Math.ceil(ply/2)+(ply%2?' . ':' … ')+m.slice(0,2)+'–'+m.slice(2):'Start';
 v.el.querySelector('.branch').textContent=v.key==='d6'?'2…d6':'11…Kd8';
 v.el.querySelector('.branch').className='branch '+(v.key==='d6'?'blue':'green');
}
const views=Array.from(abc,(letter,i)=>{
 let el=document.createElement('article');el.className='panel worker';
 el.innerHTML='<div class=head><div class=key><span class=id>'+letter+'</span><span class=branch>GB10</span></div><span class=move>Waiting</span></div><div class=feed tabindex=0 role=button aria-label="Expand worker '+letter+'"><canvas width=576 height=576></canvas><video playsinline muted autoplay></video></div><div class="row"><b class=through>—</b><span class=tag>Sync</span></div><div class=stats></div><div class=note></div>';
 $('boards').append(el);
 const canvas=el.querySelector('canvas'),video=el.querySelector('video'),feed=el.querySelector('.feed');
 if(canvas.captureStream){
  video.muted=true; video.srcObject=canvas.captureStream(4);
  video.play().catch(()=>video.hidden=true);
 }else video.remove();
 feed.onclick=()=>document.fullscreenElement?document.exitFullscreen():feed.requestFullscreen();
 feed.onkeydown=e=>{if(e.key==='Enter')feed.click()};
 return {el,ctx:canvas.getContext('2d'),index:0,key:i%2?'focus':'d6',frames:[]}
});
function advance(v,i,reset=false){
 const n=nodes[i];if(!n)return;
 if(reset||!v.frames.length||++v.index>=v.frames.length){
   v.key=$('channel').value==='mix'?(v.key==='d6'?'focus':'d6'):$('channel').value;
   v.frames=n[v.key].frames;v.index=0;
 }
 if(v.frames.length)render(v);
}
function tick(){if(!paused)views.forEach((v,i)=>advance(v,i));setTimeout(tick,+$('speed').value)}
tick();$('channel').onchange=()=>views.forEach((v,i)=>advance(v,i,true));
$('pause').onclick=()=>{paused=!paused;$('pause').textContent=paused?'Play':'Pause'};
const names={b1a3:'Na3',d1c2:'Qc2',d1a4:'Qa4',a2a3:'a3',a2a4:'a4',b2b3:'b3',b2b4:'b4',f2f4:'f4',g2g4:'g4',b5b6:'b6'};
const status=([t,k])=>now()-t>920?'<span class=warn>Stale</span>':k===0?'<span class=green>OK</span>':k===-1?'Running':'<span class=warn>Retry</span>';
function update(data){
 end=data.end||0;nodes=data.nodes||[];
 let good=nodes.filter(Boolean),sum=f=>good.reduce((a,n)=>a+f(n),0);
 $('online').textContent=good.length+' / 4 connected';$('online').className='tag'+(good.length===4?'':' warn');
 views.forEach((v,i)=>{
   const n=nodes[i],q=s=>v.el.querySelector(s);
   v.el.classList.toggle('offline',!n);
   if(!n){q('.tag').textContent='Offline';q('.through').textContent='—';q('.stats').textContent='';q('.note').textContent='No telemetry';return}
   if(!v.frames.length)advance(v,i,true);
   let age=now()-n[v.key].last;
   q('.tag').textContent=age>90?'Stale':'Live';q('.tag').className='tag'+(age>90?' warn':'');
   q('.through').textContent=(n.focus.rates.at(-1)+n.d6.rates.at(-1)).toFixed(2)+' M/s';
   q('.stats').innerHTML=[['GPU',n.load,Math.round(n.load)+'%'],['RAM',(1-n.available/n.ram)*100,Math.round(n.ram-n.available)+' GiB']].map(([label,p,val],k)=>'<div class=row><span class=muted>'+label+'</span>'+val+'</div><div class="bar '+(k?'ram':'')+'"><div style="width:'+p+'%"></div></div>').join('');
   q('.note').textContent='Kd8 wave '+n.focus.wave+' · d6 wave '+n.d6.wave;
 });
 if(!good.length){history=[];chart();for(let k of ['rate','gpu','ram','verified','joins','ruled','capacity','watts'])$(k).textContent='—';$('branches').innerHTML=$('health').innerHTML='';$('sample').textContent='Waiting for worker telemetry';return}
 history=good[0].focus.rates.map((_,j)=>{let x=sum(n=>n.focus.rates[j]),y=sum(n=>n.d6.rates[j]);return [x+y,x,y]});
 chart();$('rate').innerHTML=history.at(-1)[0].toFixed(2)+' <span>M nodes/s</span>';
 $('gpu').textContent=Math.round(sum(n=>n.load)/good.length)+'%';
 $('watts').textContent=Math.round(sum(n=>n.power))+' W reported GPU power';
 $('ram').innerHTML=Math.round(sum(n=>n.ram-n.available))+' <span>GiB</span>';
 $('capacity').textContent='of '+Math.round(sum(n=>n.ram))+' GiB visible';
 $('verified').textContent=fmt(sum(n=>n.focus.verified+n.d6.verified));
 $('joins').textContent=fmt(sum(n=>n.focus.joined+n.d6.joined));
 $('health').innerHTML=nodes.map((n,i)=>'<tr><td>GB10 '+abc[i]+'</td>'+(n?'<td>'+(n.used==null?'—':Math.round(n.used)+'%')+'</td><td>'+n.temp+'°C</td><td>'+Math.round(n.power)+' W</td><td>'+status(n.share)+'</td><td>'+status(n.pull)+'</td>':'<td colspan=5>Unavailable</td>')+'</tr>').join('');
 $('sample').textContent='Through '+clock(end)+' · Refresh every 10 s · '+(good.length===4?'Four nodes reporting':'Partial totals');
 const seeds=Object.assign({},...good.map(n=>n.d6.seeds));let wins=0,total=0;
 $('branches').innerHTML=Object.keys(names).map(k=>{
   if(!seeds[k])return '<span>'+names[k]+' —</span>';
   const [sign,open,count]=seeds[k],closed=sign?0:count-open;
   wins+=closed;total+=count;
   return '<div class=pill><b>'+names[k]+'</b><div class="bar ram"><div style="width:'+100*closed/count+'%"></div></div><span>'+(sign?'Review':closed+' / '+count)+'</span></div>';
 }).join('');
 $('ruled').textContent=Object.values(seeds).some(x=>x[0])?'Review seed':wins+' / '+total;
}
async function poll(){try{let r=await fetch('/data',{signal:AbortSignal.timeout(5000)});let a=await r.json();update(now()-a.end>45?{}:a)}catch{update({})}setTimeout(poll,5000)}
poll();
