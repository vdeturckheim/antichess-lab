#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=build/c4root
r=proving-c4/priority
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
bash "$r/export.sh" probe duel >"$out/train.csv"
bash "$r/export.sh" fast slow >"$out/test.csv"
for suite in duel slow;do
  while read -r color;do
    base=$d/$suite$color
    awk '{print NR,$1}' "$base.tsv" |while read -r i key;do
      if [[ -s $base/$i.checked ]];then
        file=$suite$color-$i.dag
        cp "$base/$i.dag" "$out/$file"
        echo "$file,$key,$(cat "$base/$i.checked")"
      fi
    done
  done <<< $'B\nW'
done | sort >"$out/verified.csv"
{
  echo 'run,row,key,status,tree,expanded,used,generated,hits,search_s,total_s,pn,dn,cut,visits,replayed'
  for name in probeB probeW duelB duelW fastB fastW slowB slowW;do
    awk -v d="$d" -v t="$name" '{
      f=d"/"t"/"NR".csv";if((getline row<f)!=1)exit 1;close(f)
      f=d"/"t"/"NR".checked";ok=((getline z<f)>0);close(f)
      print t,NR,$1,row,ok
    }' OFS=, "$d/$name.tsv"
  done
} | gzip -n >"$d/trials.csv.gz"
# Include the verified manifest and exclude training tables from the archive.
(cd "$out";tar -czf "$OLDPWD/$d/duel.tar.gz" verified.csv *.dag)
cp "$out/train.csv" "$out/test.csv" "$d/"
