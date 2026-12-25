#!/usr/bin/env bash
set -euo pipefail
s=bench/hard-search
"$s/layers-records.sh" bishop queen knight focus2 focus2p focus3 focus3p foursmall fourwide stage5g stage6g stageprobe stageforced stagewide stage7g stage8g stage9g stage10g stagehalf stagequarter stage11p stagebishop stagequeen stage11g stagedirect stagebroad stage12g stage13g stage14g stage15g stage16mix stage17g stage18mix staged3 stageb2 staged4k stageb4 staged5 stageunit stageall1k stagew1 stage22 stageq1 stageq2 stageq1p stageq3 stageq4 stagew2 stageq5 stageq6 stagew3 stageq7 stageq8 stagew4 stagew5 stageq9 stageq10 stageq9p stagew6 stageq11 stagew7 stageq11p stageq12 stageq13 stageq14 stagemini1 stageq13p stageq14p stageq15 stageq15p stagew8 stageq16 stageq17 stageq16p stagemini2 stageq18 stagew9 stageq18p stageq19 stagew10 stageq19p ban1 ban2 ban3 ban4 stagew11 stageq20 stagew12 stagemini3 stageq21 stagemini4 stageq22 ban5 ban6 stageq23 stageq23c stageq21p stageq24 stagew13 stagemini5 stageq24p stageq25 ban7 stagew14 stagew15 stagemini6 ban8 stagew16 ban9 ban10 ban11 stageq26 staged20k stagemini7 stageq26p ban12 stageseed1 stagemini8 stagew17 ban13 stageseed2 stageseed3 stagemini9 stageq27 ban14 stageseed4 stagemini10 ban15 stagemini11 stageseed5 ban16 stagemini12 stagegraph1 stagegraph2 stagemini13 stagegraph3 ban17 ban18 ban19 stagegraph4 stagegraph5 stagegraph6 stagemini14 stagegraph7 stagemini15 ban20 stagegraph8 stagegraph9 stagemini16 stagegraph10 ban21 stagemini17 stagegraph11 stagemini18 stagegraph12 stagegraph13 ban22 stagegraph14 stagemini19 stagecold ban23 ban24 ban25 stagecold2 stagegraph15 stagemini20 stagegraph16 stagegraph17 stagegraph18 ban26 stagemini21 stagegraph19 stagecold3 ban27 stagemini22 stagecold4 stagegraph20 stagegraph21 stagemini23 ban28 ban29 stagegraph22 stagegraph23 stagemini24 stagemini25 stagegraph24 stagemini26 stagegraph25 ban30 stagemini27 stagegraph26 stagegraph27 stagemini28 stagegraph28 stagemini29 stagegraph29 ban31 ban32 ban33 stagegraph30 stagemini30 stagegraph31 ban34 stagegraph32 ban35 stagegraph33 stagemini31 stagemini32 ban36 stagemini33 ban37 stagemini34 ban38 stagegraph34 stagemini35 ban39 stagegraph35 stagemini36 ban40 stagegraph36 stagegraph37 ban41 stagegraph38 stagemini37 stagegraph39 stagemini38 stagegraph40 stagegraph41 ban42 ban43 stagemini39 ban44 stagegraph42 stagegraph43 stagemini40 ban45 stagegraph44 stagegraph45 stagegraph46 stagegraph47 stagemini41 ban46 stagemini42 stagegraph48 stagemini43 stagegraph49 stagegraph50 stagegraph51 ban47 stagewide23 stagemini44 stagegraph52 stagegraph53 ban48 stagegraph54 stagegraph55 stagegraph56 stagegraph57 stagemini45 stagegraph58 stagegraph59 ban49 stagegraph60 stagegraph61 stagemini46 stagegraph62  ban50 stagegraph63 stagegraph64 stagegraph65 stagegraph66 stagegraph67 stagegraph68 stagegraph69 stagegraph70 stagegraph71 stagegraph72 stagegraph73 stagegraph74 stagegraph75 stagegraph76 stagegraph77 stagemini47 stagegraph78 ban51 stagegraph79 stagegraph80 stagemini48
mv build/waves.csv build/focus.csv
gzip -nc9 build/focus.csv >build/focus.csv.gz
{
  echo 'wave,id,imports,shared,saturations,states_before_pruning,expanded,dag_states,choices,height,max_quiet'
  awk -F, '$1~/^stage(seed|graph)/{print $1,$2}' build/focus.csv |while read -r wave id;do
    base=build/split-$wave/$id
    a=$(awk '/^#imports /{i=$2}/^#shared /{c=$2}/^#saturated /{s=$2}/^#min /{m=$2;e=$3}END{print i","c","s","m","e}' "$base.edges")
    b=,,,
    if [[ -s $base.dag.replay ]];then b=$(cut -d, -f3-6 "$base.dag.replay");fi
    echo "$wave,$id,$a,$b"
  done
} >build/seeded.csv
# Match every successful row to a standalone replay. A graph can have
# an expanded tree size far above the ordinary JSON output limit.
awk -F, '$5=="win"||$5=="loss"||$5=="graph" {print $1,$2,$5,$6}' build/focus.csv |while read -r wave id outcome size;do
  file=build/split-$wave/$id
  if [[ $outcome == graph ]];then
    replay=$(cut -d, -f1,2 "$file.dag.replay")
    [[ $replay == "win,$size" ]]
  else
    [[ $(<"$file.replay") == "$outcome,$size" ]]
  fi
done
