# 8.Kxd2 beats 7...Qxd2

White wins in antichess after **1.c4 Nc6 2.Qc2 f5 3.Qxf5 b5 4.Qxb5 d6 5.Qxc6 d5 6.cxd5 Qxd5 7.Qxe8 Qxd2**. Play **8.Kxd2**. The certificate includes all 20 legal replies. The result is specific to this history. It leaves other branches of 1.c4 open and makes no claim of historical priority.

| Starting point | Unfolded nodes | Distinct states | White choices | Maximum remaining plies |
|---|---:|---:|---:|---:|
| 7...Qxd2 | 138,690,562,131 | 405,687 | 205,503 | 132 |
| 8.Kxd2 | 138,690,562,130 | 405,686 | 205,502 | 131 |
| 8...h5 | 138,690,147,365 | 155,564 | 88,215 | 130 |
| 22.Ra7 in the ...h5 line | 138,690,007,129 | 107,410 | 65,982 | 103 |

The unfolded count visits a shared subtree every time it occurs. The compressed strategy stores one choice for each distinct White decision. Each checker generates the legal moves independently and checks the full prefix, mandatory captures, terminal wins, cycles and quiet-move bounds. The maximum length describes this strategy. Shorter wins may exist.

## Which moves mattered?

The [prior survey](../other/coverage) covered 13 of 20 Black replies with White wins. Shared DFPN obtained four direct wins against ...a6, ...c6, ...Bf5 and ...h6. Against ...Bh3, 9.Qxa8 Bxg2 10.Qxf8 Bxf1 11.Qxg7 completed a 3,440-node witness once the other bishop capture was included.

Two changes resolved the remaining major branches.

- **8...Rb8 9.Qxc8.** After 9...Rxc8 10.Nh3 Re8, switching from 11.Kc2 to 11.Kc3 allowed a complete strategy. Against 9...Rxb2, use 10.Qxc7. One difficult reply was 10...Rxb1 11.Qxa7 Rxa1 12.Qxe7 Rxc1. Taking the rook with **13.Kxc1** avoided the expensive 13.Qxf8 line. The complete ...Rb8 tree has 367,162 nodes.
- **8...h5 9.Qxh5 Rxh5 10.Nc3 Rxh2 11.Rxh2.** The earlier 9.Qxe7 policy left costly promotion lines. Here 17 of 18 replies were covered directly. After 11...Bh3 12.Rxh3 several move orders transpose. Reusing the same plan after ...Re8 or ...Rc8 and ...Nh6 reduced the work to one five-man ending after 22.Ra7. The [endgame generator](../../forcing/guide/) provided a finite strategy. The strategy can be replayed without tablebases.

## Rebuild and check on Linux

Run at the repository root with the [week tools](../../../). Use an empty temporary directory.

```sh
week=bench/deterministic/week
p=$week/recovery/pawn
tmp=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$tmp/w"
bash "$p/nh4/build.sh" "$tmp/w" "$tmp/white"
bash "$p/kd2/replay.sh" "$tmp/w" "$tmp/white" "$tmp/result"
bash "$p/kd2/retry.sh" "$tmp/white" "$tmp/w" "$tmp/trial" 1 2
```

`replay.sh` checks the supplied five-man DAG, composes the checked JSON trees and verifies the final strategy with both array and bitboard rules. It also checks that omitting ...h5 leaves exactly that missing reply. The standalone output consists of `result/manifest`, `result/sign` and `result/proof/1.dag`. The sign is relative to the player to move. It is positive for White after 7...Qxd2 and negative for Black after 8.Kxd2.

[Trial data](trials.tsv) record 192 native search calls, including unsuccessful policies, with 4,498,404,571 total expansions. The labels group exploratory runs. The file includes repeated positions across trials. Times are single-call solver wall seconds under shared load and exclude independent checks, merges and endgame generation. They cannot establish a CPU versus GPU speedup. `retry.sh` takes one-based data rows and checks the deterministic search counters, then verifies any recovered trees. Search numbers and incomplete frontiers have no proof value.
