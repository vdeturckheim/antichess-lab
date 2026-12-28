import http from 'node:http';
import {readFileSync} from 'node:fs';
import {execFile} from 'node:child_process';
import {promisify} from 'node:util';
const run=promisify(execFile);
const config=JSON.parse(readFileSync(new URL('../build/observatory.json',import.meta.url)));
const port=48761,host='127.0.0.1';
let tailnet;
try{tailnet=JSON.parse(readFileSync(new URL('../build/dashboard-tailnet.json',import.meta.url)))}
catch(e){if(e.code!=='ENOENT')throw e}
let snapshot={nodes:[]},lastView=Date.now(),busy=false;
const previous=[];
async function sample({host,worker},i,end){
  if(!/^[a-z0-9_-]+$/i.test(worker)||!/^\w[\w.@-]*$/.test(host))throw Error();
  const cmd=`set -e;cd antichess-lab/build/${worker}/focus
nvidia-smi --query-gpu=utilization.gpu,temperature.gpu,power.draw --format=csv,noheader,nounits
awk '/MemTotal:/{t=$2}/MemAvailable:/{print t,$2}' /proc/meminfo
awk 'NR==1{for(i=2;i<=9;i++)t+=$i;printf "%.0f %.0f\\n",t,$5+$6}' /proc/stat
for f in lane/share2/log lane/pull/log;do awk '/^status /{s=$2}/^round /{t=$3;s=-1}END{print t+0,s+0}' "$f";done
./live-sample ${end}`;
  const {stdout}=await run('/usr/bin/ssh',['-o','BatchMode=yes','-o','ProxyCommand=none','-o','ConnectTimeout=4',host,cmd],{timeout:8500});
  const [gpu,mem,cpu,share,pull,json]=stdout.trim().split('\n');
  const [load,temp,power]=gpu.split(',').map(Number);
  const [ram,available]=mem.split(' ').map(Number);
  const [t,idle]=cpu.split(' ').map(Number),p=previous[i];
  const used=p&&t>p.t?100*(1-(idle-p.idle)/(t-p.t)):null;
  previous[i]={t,idle};
  return {...JSON.parse(json),load,temp,power,ram:ram/1048576,available:available/1048576,used,
    share:share.split(' ').map(Number),pull:pull.split(' ').map(Number)};
}
async function refresh(){
  if(busy||Date.now()-lastView>60000)return;
  busy=true;
  try{
    const end=Math.floor(Date.now()/1000)-15;
    const data=await Promise.allSettled(config.map((n,i)=>sample(n,i,end)));
    snapshot={end,nodes:data.map(x=>x.status==='fulfilled'?x.value:null)};
  }finally{busy=false}
}
refresh();setInterval(refresh,10000);
http.createServer((req,res)=>{
 const user=req.headers['tailscale-user-login'];
 const local=req.headers.host===host+':'+port && user===undefined;
 const remote=tailnet?.login && req.headers.host===tailnet.authority && user===tailnet.login;
 if(!(local||remote)||req.method!=='GET'){res.writeHead(403);return res.end();}
 res.setHeader('Cache-Control','no-store');
 res.setHeader('Cross-Origin-Resource-Policy','same-origin');
 res.setHeader('X-Frame-Options','DENY');
 if(req.url==='/data'){
   if(Date.now()-lastView>60000){lastView=Date.now();refresh()}
   lastView=Date.now();res.setHeader('Content-Type','application/json');return res.end(JSON.stringify(snapshot));
 }
 if(req.url==='/view.js'){res.setHeader('Content-Type','text/javascript');return res.end(readFileSync(new URL('./view.js',import.meta.url)))}
 if(req.url!=='/'){res.writeHead(404);return res.end()}
 res.setHeader('Content-Type','text/html; charset=utf-8');
 res.end(readFileSync(new URL('./index.html',import.meta.url)));
}).listen(port,host);
