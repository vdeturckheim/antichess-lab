#!/usr/bin/env bash
# Linux fixture, no graphics card required. The allocation readings are
# supplied to the predicate directly. The process and listener are real.
set -euo pipefail
source "$(dirname "$0")/arena.sh"
t=$(mktemp -d)
pid=
cleanup(){
    if [[ -n $pid ]];then kill "$pid" 2>/dev/null || true;wait "$pid" || true;fi
    rm -rf -- "$t"
}
trap cleanup EXIT
cd "$t"
mkdir .frontier
g++ -x c++ -std=c++23 -o server - <<'CPP'
#include <sys/file.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>
#include <fcntl.h>
int main(){
    sockaddr_un a{AF_UNIX,".frontier/socket"};
    int lock=open(".frontier/owner",O_CREAT|O_RDWR,0600);
    int sock=socket(AF_UNIX,SOCK_SEQPACKET,0);
    if(lock<0 || flock(lock,LOCK_EX|LOCK_NB) || sock<0 ||
        bind(sock,(sockaddr*)&a,sizeof(a)) || listen(sock,2))return 1;
    pause();
}
CPP
./server &
pid=$!
for i in {1..100};do [[ ! -S .frontier/socket ]] || break;sleep .02;done
accept(){ resident_process "$t" "$pid" 43002 41000000 36500000; }
reject(){ if resident_process "$t" "$@";then echo "unexpected acceptance" >&2;exit 1;fi; }
accept
# Replace the executable, keeping the old process and listener intact.
cp server fresh
mv fresh server
accept
reject "$pid" 40999 41000000 36500000
reject "$pid" 43002 40499999 36500000
reject "$pid" NA 41000000 36500000
reject "$$" 43002 41000000 36500000
mv .frontier/owner prior
touch .frontier/owner
reject "$pid" 43002 41000000 36500000
mv prior .frontier/owner
mv .frontier/socket retired
reject "$pid" 43002 41000000 36500000
echo 'PASS resident arena checks'
