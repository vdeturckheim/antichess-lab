# Black can hold after 11.Qxf8 Rxf2 12.Qxg8

This history reaches a similar ending to the [11.Qxe7 analysis](../material/). Here the queen is on e7 after Black's fourteenth move, so 15.Qxg5 is an extra legal choice. We verified it independently. The two lines reach the same board after 15.Qxc7.

```text
1.c4 Nc6 2.Qb3 Nb4 3.Qxb4 d5 4.cxd5 Qxd5 5.Qxb7 Qxg2
6.Qxa8 Qxh2 7.Qxc8 Qxf2 8.Kxf2 g5 9.Rxh7 Rxh7 10.Qxe8 Rh2
11.Qxf8 Rxf2 12.Qxg8 Rxe2 13.Qxf7 Rxd2 14.Qxe7 Rxb2
15.Qxc7 Rxb1 16.Rxb1 g4 17.Qxa7 g3
```

Black's choices in this line prevent White from forcing a win after 12.Qxg8. Both replay engines checked every White alternative. There are ten small Black wins before turn 18, then 253 Black terminals and 43 cases covered by the [bishop argument](../material/#why-the-material-bound-holds). The certificate leaves the distinction between a Black win and a draw unresolved. White can still try 12.Qxe7 or 12.Qxf7 after 11...Rxf2.

## Replay

With the [week binaries](../../../../../../build.sh), a C++23 compiler and an unused directory, run

```sh
p=bench/deterministic/week/recovery/strike/b7c7/rh2/next/f8
w=$PWD/build/cluster-bin
bash "$p/replay.sh" "$w" build/qf8-g8
```

The wrapper verifies all ten full-history trees, checks Black to move and compares the complete game traces from each independent rule engine. Both use the same strategy and material argument. No tablebase is required.

To repeat the short CPU searches with the [shared solver](../../#search-again), run

```sh
mkdir build/qf8-repeat
cut -f1 "$p/cut.tsv" >build/qf8-repeat/keys
while read -r key;do
    QUIET=16 build/rh2-search/split "$key" black 3200000 13 10 10 build/qf8-repeat/holes
    test ! -s build/qf8-repeat/holes || exit 1
done <build/qf8-repeat/keys >build/qf8-repeat/trees
cmp "$p/cut.tsv" build/qf8-repeat/trees
```
