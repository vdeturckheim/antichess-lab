#!/bin/bash
set -eu
umask 077
while true;do
 if curl -fsS --max-time 5 "$1/data" -o next.json && jq -e '.nodes|length==4' next.json >/dev/null;then
   mv next.json data.json
 fi
 if [[ -s data.json ]];then
   jq -r '
   def rate: ((.focus.rates[-1]+.d6.rates[-1])*100|round)/100;
   [.nodes[]|select(.!=null)] as $n |
   "<!doctype html><meta charset=utf-8><meta name=viewport content=\"width=device-width,initial-scale=1\"><meta http-equiv=refresh content=20><title>1.c4 live</title><style>body{background:#0c1219;color:white;font:16px system-ui;max-width:480px;margin:7vh auto;padding:20px}b,a{color:#68e4bb}strong{font-size:42px}div{padding:17px 0;border-bottom:1px solid #36414a}small{color:#afc4dc}a{display:inline-block;padding:15px 0}</style><b>ANTICHESS LAB</b><h1>1.c4 · Unresolved</h1><small>Snapshot "+(.end|todateiso8601)+"</small><p><strong>"+(($n|map(rate)|add // 0)*100|round/100|tostring)+"</strong> M nodes/s</p><small>5 min average · "+($n|length|tostring)+" of 4 workers</small>"+
   ([.nodes|to_entries[]|select(.value!=null)|"<div>GB10 "+("ABCD"[.key:.key+1])+" · <b>"+(.value|rate|tostring)+" M/s</b> · GPU "+(.value.load|tostring)+"%</div>"]|join(""))+
   (if now-.end>60 then "<p>Offline · last saved snapshot</p>" else "" end)+
   "<p>"+(($n|map(.focus.verified+.d6.verified)|add // 0)|tostring)+" verified records</p><a href=/full>Open graphs and board feeds →</a><p><small>Refreshes every 20 seconds. Check snapshot time for freshness.</small></p>"' data.json >next.html && mv next.html mobile.html
 fi
 sleep 12
done
