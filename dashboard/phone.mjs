// DNS-independent dashboard fallback for macOS. Bind only the Tailscale IPv4.
import http from 'node:http';
import {readFileSync} from 'node:fs';
import {execFile} from 'node:child_process';
import {promisify} from 'node:util';
const run=promisify(execFile);
const {login}=JSON.parse(readFileSync(new URL('../build/dashboard-tailnet.json',import.meta.url)));
const cli='/usr/local/bin/tailscale';
async function ts(...args){
  return (await run(cli,args,{timeout:3500})).stdout.trim();
}
const ip=await ts('ip','-4'),port=48762;
if(!login||!/^100\.(?:6[4-9]|[7-9]\d|1[01]\d|12[0-7])\.\d+\.\d+$/.test(ip))throw Error('Missing private interface');
http.createServer(async(req,res)=>{
  const deny=code=>{res.writeHead(code,{'Cache-Control':'no-store'});res.end()};
  if(req.method!=='GET'||req.headers.host!==ip+':'+port||!['/','/view.js','/data'].includes(req.url))return deny(403);
  try{
    const addr=req.socket.remoteAddress;
    const who=JSON.parse(await ts('whois','--json',addr));
    if(who.UserProfile?.LoginName!==login || who.Node?.Tags?.length)return deny(403);
  }catch{return deny(403)}
  const proxy=http.get({host:'127.0.0.1',port:48761,path:req.url},up=>{
    res.writeHead(up.statusCode,up.headers);
    up.pipe(res);
  });
  proxy.on('error',()=>{if(!res.headersSent)deny(502);else res.destroy()});
}).listen(port,ip);
