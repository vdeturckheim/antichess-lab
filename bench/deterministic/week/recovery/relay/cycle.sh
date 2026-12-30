#!/usr/bin/env bash
# One immutable wave. Run each phase on all ranks before starting the next.
set -euo pipefail
umask 077
export LC_ALL=C
w=$(realpath "$1")
vault=$(realpath "$2")
home=$(realpath "$3")
wave=$4
phase=$5
rank=$(<"$vault/rank")
[[ $rank =~ ^[0-3]$ && $wave =~ ^[A-Za-z0-9_-]+$ && $(wc -l <"$vault/peers") == 4 ]]
[[ $(<"$home/routes.rank") == "$rank" ]]
base=$home/relay/$wave
bin=${RELAY_BIN:-$w/relay}
mkdir -p "$base"
cd "$base"
exec 9>lock
flock -n 9
export RSYNC_RSH="ssh -o BatchMode=yes -o StrictHostKeyChecking=yes -o ConnectTimeout=5"
headroom(){
    (( $(awk '/MemAvailable:/{print $2}' /proc/meminfo) >= ${MIN_RAM_KB:-42000000} ))
    (( $(df -Pk .|awk 'END{print $4}') >= ${MIN_FREE_KB:-180000000} ))
}
publish(){
    local f=$1 tmp
    tmp=$(mktemp .bundle.XXXXXX)
    zstd -q -T1 -3 -c "$2" >"$tmp"
    mv -T "$tmp" "$f.$rank.zst"
    sha256sum "$f.$rank.zst" >"$f.$rank.sha.tmp"
    mv -T "$f.$rank.sha.tmp" "$f.$rank.sha"
}
fetch(){
    local name=$1 i host remote file hash
    remote=${RELAY_PATH:-antichess-lab/build/week/relay}/$wave
    [[ $remote =~ ^[a-zA-Z0-9_/-]+$ ]]
    for i in {0..3};do
        file=$name.$i
        if (( i != rank ));then
            host=$(awk -v n=$((i+1)) 'NR==n{print $1}' "$vault/peers")
            [[ $host =~ ^[a-zA-Z0-9.]+$ ]]
            rsync --timeout=90 "$host:$remote/$file.sha" "$file.sha"
            rsync --timeout=180 "$host:$remote/$file.zst" "$file.zst"
        fi
        read -r hash _ <"$file.sha"
        [[ $hash =~ ^[a-f0-9]{64}$ ]]
        echo "$hash  $file.zst"|sha256sum --quiet -c -
        zstd -qdc "$file.zst"
    done
}
track(){
    local k="$1" r use root
    [[ -s $k/timeline && ! -f $k/verdict.gz && ! -s $k/verified/1.dag ]] || return 0
    r=$(find "$k" -mindepth 1 -maxdepth 1 -type d -name 'round.*'|sort -V|tail -1)
    [[ -n $r ]] || return 0
    use=cpu
    if [[ -s $r/after/report ]];then use=after;fi
    if [[ -s $r/choice ]];then read -r _ _ use <"$r/choice";fi
    [[ -s $r/$use/gaps ]] || return 0
    root=${k##*/}
    awk -v k="$root" -v n="${LIMIT:-256}" 'FNR<=n{print k "\t" $1}' "$r/$use/gaps"
}
ask(){
    local db=$1 name=$2 k
    shift 2
    [[ -s $db ]] || return 0
    printf '%s\t%s\n' "$name" "$db" >>sources
    for k in "$@";do track "$k";done >"$name.gaps"
    if [[ -s $name.gaps ]];then
        "$bin" ask "$db" "$name.gaps" >>want 2>"$name.ask"
        printf '%s\t%s\n' "$name" "$db" >>targets
    fi
}
mine(){
    local name=$1 db=$2
    headroom
    "$bin" mine "$db" <union >"$name.part" 2>"$name.mine"
    mv "$name.part" "$name.found"
}
dual(){
    if [[ -s $1 ]];then
        "$w/check" <"$1" >"$1.sign"
        "$w/bits" <"$1" |cmp - "$1.sign"
    fi
}
headroom
start=$(date +%s%N)
[[ ! -e $phase.ok ]]
case "$phase" in
    ask)
        : >sources; : >targets; : >want
        for name in strike king6 openg2 glass pawn8 other7 reply7c;do
            b=$home/$name
            ask "$b/checked.db" "$name" "$b"/xc*
        done
        for k in "$home"/alternatives/knight/attempt/xc*;do
            ask "$k/cache.db" "${k##*/}" "$k"
        done
        if [[ -s $home/fleet/library.db ]];then
            printf 'fleet\t%s\n' "$home/fleet/library.db" >>sources
        fi
        publish want want
        ;;
    mine)
        [[ -s ask.ok ]]
        fetch want >union
        jobs=()
        while read -r name db;do
            if [[ ! -f $name.found ]];then
                mine "$name" "$db" &
                jobs+=("$!")
                if (( ${#jobs[@]} >= ${READERS:-2} ));then
                    for pid in "${jobs[@]}";do wait "$pid";done
                    jobs=()
                fi
            fi
        done <sources
        for pid in "${jobs[@]}";do wait "$pid";done
        cat ./*.found >found
        publish found found
        ;;
    match)
        [[ -s mine.ok ]]
        fetch found >answers
        while read -r name db;do
            headroom
            "$bin" match "$db" "$name.gaps" <answers >"$name.hits" 2>"$name.match"
            dual "$name.hits"
            zstd -q -T1 -f "$name.hits" -o "$name.hits.zst"
        done <targets
        [[ -s targets ]]
        sha256sum ./*.hits.zst >manifest
        ;;
    install)
        [[ -s match.ok ]]
        sha256sum -c --quiet manifest
        while read -r name db;do
            headroom
            [[ -s $db ]]
            zstd -qdc "$name.hits.zst" >installing
            if [[ -s installing ]];then
                dual installing
                "$w/book" "$db" add <installing 2>"$name.install"
            fi
        done <targets
        rm -f installing installing.sign
        # Keep the compressed, checked certificates and their provenance.
        # Scratch includes answers from peers already consumed in match.
        rm -f -- union want answers found ./*.found ./*.hits ./*.hits.sign \
            ./want.?.zst ./found.?.zst
        ;;
    *) exit 2;;
esac
echo "$((($(date +%s%N)-start)/1000000))" >"$phase.ok"
echo "$rank $phase $(<"$phase.ok") ms"
