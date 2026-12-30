# 12...Rh3 draws in two move orders

**Both players can avoid defeat after 12...Rh3.** This eliminates a proposed Black win in the [2.g4 experiment](../). Other Black moves after 12.Bxd2 remain open. Nothing here settles 2.g4 or 1.c4.

```text
1.c4 Nc6 2.g4 b5 3.cxb5 Nf6 4.bxc6 Nxg4 5.cxd7 Nxh2
6.Rxh2 Kxd7 7.Rxh7 Rxh7 8.Qa4 Ke6 9.Qxa7 Rxa7 10.a3
10...Rxa3 11.Nxa3 Qxd2 12.Bxd2 Rh3
13.Nxh3 g5 14.Bxg5 Bd7 15.Bxe7 Kxe7 16.Rd1 Bxh3 17.Bxh3 Kd7
```

The other order is **10...Qxd2 11.Bxd2 Rxa3 12.Nxa3 Rh3**. The replay checks both full histories. The moves on the last line are the only drawing continuation through 17...Kd7 at the decisions listed below. A deviation by either player at these decisions gives the opponent a verified win.

| Position | Drawing move | Alternatives that lose |
|---|---|---:|
| After 12...Rh3 | 13.Nxh3 | 1 |
| After 13.Nxh3 | 13...g5 | 14 |
| After 13...g5 | 14.Bxg5 | 1 |
| After 14.Bxg5 | 14...Bd7 | 14 |
| After the forced 15.Bxe7 | 15...Kxe7 | 1 |
| After 15...Kxe7 | 16.Rd1 | 19 |
| After the forced 16...Bxh3 17.Bxh3 | 17...Kd7 | 11 |

## How the proof works

A safety policy supplies one legal move for its owner and includes every legal move of the other side. Every reachable terminal must favor the owner. A closed cycle can preserve safety because a repetition or move-clock draw prevents defeat. It cannot certify a win. A draw requires two such guarantees at the same position.

* The [Black policy](data/black.zst) starts after 17.Bxh3, selects 17...Kd7 and covers 10,763,414 positions under the small-board symmetry reduction. The [two checkers](../../../strike/nxh3/kd8/) independently confirm 7,328,582 choices, 40,577,148 legal White moves and 360,982 terminal positions.
* White has a [28,905-position defense](data/kd7.zst) against 17...Kd7 and [finite wins](data/dag.sign) against the other eleven moves. White must choose 18.Bxd7, since [18.Rxd7 loses](data/rook.dag). The safety policy covers 49,414 Black moves.
* Moving backward, [two generators](siblings.cpp) reconstruct all legal alternatives. The [29 White wins](data/sign) cover 13,755 nodes. The other 21 alternatives have [Black wins](../a3.gz). Every witness is checked from the original position. The script requires exact equality of the generated and certified sets.

## Replay without tablebases

Run on Linux from the repository root with C++23, GNU coreutils, Bash, gzip, zstd and the [week build dependencies](../../../../). Checks require no GPU. The two large safety replays run concurrently. Before the 17-node rook test was added, replay took 81.95 seconds on worker A, 82.11 on C and 80.85 on D, including compilation and both capture orders.

```sh
w=bench/deterministic/week
d=$w/recovery/forcing/g4/rh3
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/bin"
bash "$w/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/bin" "$t/white" "$t/check"
```

## Regenerating the safety policies

Use the [cached pilot](../../../strike/ten-g3/pilot/) and set `WDL` to the local antichess tables. The discovery collection covered most two- through five-piece classes with a partial six-piece set. Different files can change search choices. The commands below compare the actual results with the shipped streams. No external table is needed to adjudicate a certificate.

```bash
p=$w/recovery/strike/ten-g3/pilot
PILOT_CACHE=1 bash "$p/build.sh" "$t/engine"
bash "$p/build-policy.sh" "$t/policy"
root=$(cat "$d/../key")
PILOT_PRUNE=6 PILOT_SIDE=black "$t/engine/policy-seed" "$root" 4 15000000 14 0 >"$t/seed"
zstd -dcq "$d/data/hold4.zst" |cmp - "$t/seed"
"$t/policy/propose" "$root" "$t/seed" 48000000 8 /dev/null black >"$t/black"
zstd -dcq "$d/data/black.zst" |cmp - "$t/black"
"$t/policy/propose" "${root}e7d7" "$d/data/kd7.seeds" 37000000 8 /dev/null >"$t/white-defense"
zstd -dcq "$d/data/kd7.zst" |cmp - "$t/white-defense"
```

The Black generator took [118.54 seconds](data/black.time) after the initial plan on a loaded GB10 CPU. On the alternate prefix, [bitboard](data/alternate.bits.time) and [mailbox](data/alternate.mail.time) verification took 26.67 and 31.10 seconds concurrently. Each time file reports seconds and peak RSS in KiB. The [finite endgame trials](data/trials.tsv) give individual measurements including both checks. The [DFPN logs](data/screen.log) also include failed and alternative searches. Their first rows give history, proof number, disproof number and reuse count. Their second rows give history, expansions, allocated slots used, retained trees, pending histories and seconds. These records do not measure total discovery time.

Early proposals treated a blessed loss as an ordinary neutral hint. The continuation sometimes ran out of safe moves. The safety generator now orders moves with the unclocked labels. Both independent verifiers use only legal moves and the proposed strategies.
