# Two queen moves lead to the same two endgames

After **1.c4 b5 2.cxb5 d6 3.b6**, the [bishop plan](../README.md) needs White wins against six outstanding replies. This study examines three of them. **All three remain unresolved.** The main result is a smaller set of positions to search under a particular White strategy. We also found direct transfers from 1.e3, all deep inside branches where we already had proofs.

## Start with the compulsory capture

The 3...axb6 line continues 4.g4 Bxg4 5.f3 Bxf3 6.Nxf3 Rxa2 7.Rxa2. The 3...cxb6 line continues 4.g4 Bxg4 5.f3 Bxf3 6.Nxf3. Antichess requires a capture whenever one is available.

| Line | Black choices after the forced capture | Checked White wins | Missing |
|---|---:|---:|---|
| 3...axb6, 7...Na6 8.Rxa6 | 19 | 14 | b5, g5, Qa8, Kd7, Nh6 |
| 3...axb6, 7...g5 8.Nxg5 | 20 | 19 | Na6 |
| 3...cxb6, 6...g5 7.Nxg5 | 21 | 13 | b5, f6, h5, h6, Nd7, Qc7, Qc8, Kd7 |

The [46 supporting strategies](support.tsv.gz) contain 115,544 expanded nodes. [Missing histories](missing.tsv) include the board and clock. The first two rows share a target. **7...Na6 8.Rxa6 g5 9.Nxg5** and **7...g5 8.Nxg5 Na6 9.Rxa6** reach the same position. A strategy must pass replay at both prefixes. White has other captures on move nine. We checked [two Black wins](refuted.tsv.gz) after 7...g5 8.Nxg5 Na6 9.Nxf7 and 7...Na6 8.Rxa6 Qa8 9.Rxa8.

## A shared continuation against 7...Qc7 and 7...Qc8

On the c-pawn line after 6...g5 7.Nxg5, Black can place the queen on c7 or c8. White answers **8.Nxh7**. The package covers 8...Qxc1 in both cases. After 8...Rxh7 White plays 9.Na3. Both orders of the next Black captures converge.

| First capture | Continuation |
|---|---|
| 9...Rxh2 | 10.Rxh2 Qxc1 11.Rxc1 |
| 9...Qxc1 | 10.Rxc1 Rxh2 11.Rxh2 |

All four histories now lead to one Black decision. The longest continuation used here is

```text
11...Nc6 12.Rxc6 Rd8 13.Rxb6 axb6 14.e3 b5
15.Nxb5 Rb8 16.Nxd6 Rxb2 17.Nxf7 Rxd2 18.Kxd2 Kxf7
19.Kc1 Kg6 20.Rh7 Kxh7 21.e4
```

The verifier enumerates every Black choice along these routes. Of 330 replies outside the chosen paths, **322 have [White wins](queens.tsv.gz)** totaling 18,310 expanded nodes. The eight other histories reduce to [two nine-piece positions](ends.tsv), each reached four ways. A verified White win against both 21...Bg7 and 21...Bh6 would settle the two queen defenses. The remaining six Black choices on the c-pawn line would still need work.

Two tempting continuations run into [Lichess antichess tablebase](https://tablebase.lichess.ovh/tables/antichess/) results. The service returned `draw` for the positions after [21...Bg7 22.e5 Bxe5 23.Kb2 Bxb2 24.a3 Bxa3](https://tablebase.lichess.ovh/antichess?fen=6n1%2F4p2k%2F8%2F8%2F8%2Fb7%2F8%2F3Q1B2%20w%20-%20-%200%2025) and [21...Bh6 22.Qd4 Bxc1 23.a3 Bxa3 24.Qh8 Kxh8](https://tablebase.lichess.ovh/antichess?fen=6nk%2F4p3%2F8%2F8%2F4P3%2Fb7%2F8%2F5B2%20w%20-%20-%200%2025). We used these probes for search guidance only. Neither is a proof about 21.e4. Earlier White alternatives deserve priority over deeper searches down these two continuations.

## Where 1.e3 helps

We can replay **111 exact 1.c4 histories** using fragments of [19 archived 1.e3 strategies](sources). The same histories also have proofs in this study. These are overlapping positions, all with two or three pieces. None settles an additional opening decision.

For example, a 1.e3 c5 line and a 1.c4 b5 line reach a white rook on c3 against a black king on e1 with Black to move and a quiet clock of three. Black loses in the same 52-node strategy at both [full histories](crossing.txt), despite different move numbers. Kings are capturable. The script extracts that strategy directly from the archived 1.e3 material and checks the byte identity of both witnesses. The 111 [destination keys](e3.keys) require no board reflections or color changes.

## Reproduce

Use Linux, Bash, GNU tar, gzip, awk and C++23 from the repository root. The replay needs no working database or remote service.

```bash
set -euo pipefail
d=bench/deterministic
p=$d/week/bishop/lab
w=$(mktemp -d)
for src in "$d/check.cpp" "$d/week/shortcut/bits.cpp" "$d/combine/combine.cpp" \
           "$d/reuse/graft.cpp" bench/frontier/expand.cpp; do
    c++ -std=c++23 -O3 -I. "$src" -o "$w/$(basename "$src" .cpp)"
done
bash "$p/verify.sh" "$w"
bash "$p/cross.sh" "$w"
```

With new evidence, `bash "$p/verify.sh" "$w" additions.tsv > queens-won.tsv` accepts a key, tab and compact JSON per line. It requires strategies for both endgames, replays each at all four prefixes, and checks the two assembled queen defenses with both engines before emitting them. The default invocation only audits partial coverage.

[Trial reports](trials.tsv) record nine exploratory CPU repair runs on a private copy of a warm strategy library. Each row gives run, history, desired color, attempts, sign, proof nodes, gaps, graph size, library hits, insertions and summed expansions. All nine roots remained unsigned after 627 total attempts and 1,900,778,166 expansions. The first pair used the standard history-length guard, and later trials raised the key-length guard from 205 to 405 bytes while retaining strict replay. One restart reused the search structure after mapping equivalent prefixes. These are historical measurements with shared cache state. The portable proofs are independently reproducible. The trials do not measure a controlled speedup.
