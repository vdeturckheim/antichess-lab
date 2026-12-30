# Only 14.Nxe2 wins for White

**14.Nxe2 wins. After 14.Bxe2, Black can prevent a White win.**
These are the two legal captures after 13...Nxe7. The same results
hold for both orders of the queen captures in the [manifest](manifest).

```text
1.c4 Nc6 2.Qb3 Nb4 3.Qxb4 d5 4.cxd5 Qxd5 5.Qxb7 Qxg2
6.Qxa8 Qxh2 7.Qxc8 Qxf2 8.Kxf2 g5 9.Rxh7 Rxh7 10.Qxe8 Rh2
11.Qxf7 Rxf2 12.Qxf8 Rxe2 13.Qxe7 Nxe7
11.Qxf8 Rxf2 12.Qxf7 Rxe2 13.Qxe7 Nxe7
```

The last two lines are alternatives. On both histories the
[winning strategy](white.zst) begins with the knight capture.
It covers all eleven Black replies. Both checkers counted 60,860
distinct positions, 28,852 White decisions and 185,146 unfolded visits,
with a longest continuation of 66 plies from 13...Nxe7. Other choices
at move 13 remain outside this result.

## What changes after the bishop capture

Black plays **14...g4 15.Bxg4 Nc8 16.Bxc8 a6 17.Bxa6 c5**.
The [Black choices](stem) then reach 446 terminal Black wins
and 116 histories where Black has only a bishop. White still has a
bishop on the opposite color. Black can never capture that bishop.
White could still win by having no legal move.

The [earlier material argument](../material/) needs care here. A
White bishop on a8 and a White pawn on b7 would be immobile if Black's
bishop blocked b8. This is a counterexample to reasoning from the
opposite bishop alone, regardless of whether that particular ending
can be forced. We therefore keep searching while the b-pawn survives.

* The [policy](black.zst) gives a Black choice by zero-based index
  in lexicographic UCI order. Both checkers use a breadth-first queue,
  seeded by sorted histories. They follow every White move, closing
  repeated positions only after scheduling their first visit. No en
  passant capture is possible against a lone bishop. Cycles are safe
  for the one-sided claim. They cannot prove a win.
* The [checked graph](hold.stats) has 707,792 distinct states and
  407,851 Black choices. There were 169,558 direct terminal exits and
  319,210 applications of the material bound. These last two numbers
  count visits, so they can overlap in position.
* Once the b-pawn disappears or promotes, the blocker enumeration
  applies. The remaining White material fits a rook, two bishops,
  a knight, any promoted piece and an a-pawn or a second promotion.
  The a-pawn cannot change file except by taking Black's last piece,
  which immediately gives Black the win. We allow any subset of the
  inventory containing the surviving bishop. The two implementations
  of the blocker test find no self-blocking arrangement.

This proves Black can avoid defeat after 14.Bxe2. A forced Black win
and a draw would both satisfy that statement.

## Independent replay and regeneration

From the checkout root on Linux, use C++23, Bash and zstd. Verification
requires no tables. The [wrapper](replay.sh) checks both histories
with the mailbox and bitboard implementations, compares placement,
side to move, en passant and clock, and tests truncated inputs.
The first White move must be g1e2. The safety check separately
requires the alternative f1e2 to be legal.

```bash
week=bench/deterministic/week
p=$week/recovery/strike/b7c7/rh2/next/bxe2
t=$(mktemp -d)
mkdir "$t/bin"
CERT_NODES=2000000 bash "$week/shortcut/build.sh" "$t/bin/jobs"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$p/replay.sh" "$t/white" "$t/check"
```

To regenerate the Black choices after the short stem, the proposer
prefers eliminating the b-pawn, giving away Black's bishop and
returning to previously reached positions. A preference never
entitles it to skip an answer.

```bash
g++ -O3 -std=c++23 -I. -I"$t/check" "$p/suggest.cpp" -o "$t/suggest"
key=$(head -1 "$p/manifest" |cut -f1)
"$t/suggest" "$key" "$p/stem" >"$t/new"
cmp "$t/new" "$t/check/policy"
```

The optional [White search](search.sh) uses shared DFPN, splitting the
five harder replies and joining the resulting trees. It additionally
needs Cargo and the [four-piece table set](../../../../nxh3/tables.sha256)
from [Lichess](https://tablebase.lichess.ovh/tables/antichess/).
Set `WDL` to the absolute directory containing those tables.
The script requires byte equality with the published stream and
independent verification under both prefixes.

```bash
JOBS=3 bash "$p/search.sh" "$t/white" "$t/new-search"
```
