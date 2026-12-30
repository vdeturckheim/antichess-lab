# Five Black replies that cannot win against 20.Nf2

**Follow-up.** The [full defense after 19...Kd8](kd8/) now covers all nine moves after 20.Nf2. The [20...Bb5 proof](extra/) brings the count under 19...Bd7 to five of fourteen. These are White wins or guarantees against defeat.

After [17.f3 Rxf3 18.gxf3 Rh3 19.Nxh3](../f3/README.md), White
can meet **either 19...Bd7 or 19...Kd8** with **20.Nf2** and avoid
defeat **against the replies listed here**. Neither move at move 19
is ruled out by this five-reply sample. Other Black replies could win.

| Black's move 19 | Black's move 20 | White's move 21 | Established result |
|---|---|---|---|
| Bd7 | Bc6 | e3 | White win in a 13-node tree |
| Bd7 | c5 | d4 | White avoids defeat |
| Kd8 | Ba6 | Bh3 | White win in a 13-node tree |
| Kd8 | Bb7 | e3 | White win in a 13-node tree |
| Kd8 | c5 | d4 | White avoids defeat |

In particular, the line with 20...c5 21.d4 cxd4 22.e3 dxe3 is
deceptively similar in both positions. The two safety policies
diverge here. White plays **23.Nh1** after 19...Bd7 and **23.Kd1**
after 19...Kd8. A non-loss certificate allows a win or a draw.
Nothing here depends on treating a search limit as a draw.

| After 20...c5 | Distinct positions | White choices | Legal Black moves checked | Terminal White wins |
|---|---:|---:|---:|---:|
| 19...Bd7 | 4,588,082 | 3,004,738 | 13,367,316 | 14,624 |
| 19...Kd8 | 27,474 | 14,692 | 120,627 | 1,718 |

These are sizes of the policies found. A different choice on one
White turn can change how many later positions are reachable. The
ratio between counts says nothing about minimum proof complexity.

## Replay and regeneration

From the checkout root on Linux with a C++23 compiler, Bash and zstd,
run the following to check the policy and finite proofs twice, without
any external table or search.

```bash
d=bench/deterministic/week/recovery/strike/nxh3
t=$(mktemp -d)
bash "$d/replay.sh" "$t/check"
```

`root` is the full history through 19.Nxh3. The three trees in
`wins.zst` use the existing tab-separated history and JSON format.
The two larger proofs `bd7-c5.zst` and `kd8-c5.zst` use the
[White policy format](../f3/README.md). The mailbox and bitboard
checkers replay each full history, require a legal choice at every
new White board, follow every legal Black reply and reject any
terminal Black win. Their counters must agree.

The optional regeneration uses Cargo, the repository leaf guide
and [Lichess antichess WDL files](https://tablebase.lichess.ovh/tables/antichess/)
through four pieces. No tables are redistributed. The list of files
actually opened in a four-piece regeneration is in `tables.sha256`.
With `WDL` pointing to the containing directory, run

```bash
(cd "$WDL" && sha256sum --check "$OLDPWD/$d/tables.sha256")
WDL=$(realpath "$WDL") bash "$d/replay.sh" "$t/new" --regenerate
```

The two policy generators use separate lists of candidate
histories (`*.keys.zst`). Each list preserves the candidate moves
selected by a partial search, including tentative continuations to
a table hit or repetition. They are suggestions only. The command
regenerates both full policies from the supplied lists and checks
byte equality. It also exercises recovery from a 1,000-byte prefix.

## What made this feasible

The search can aim for non-loss against a specific move. White
needs only to reach a set of boards where Black cannot force a
terminal win. The algorithm can revisit an earlier safe state.
A proof of a forced win would instead require finite progress.

The proposal pass traverses the graph breadth first. It prefers
already reached destinations, compulsory captures, central squares
and fewer Black choices. When it runs out of prescribed moves,
it queries a local table. A shared cache reads small files into
memory with a 512 MiB cap. Larger files fall back to direct reads.
This search uses whole-board identities and preserves en passant
markers, including those with no legal capture.

An important detail is the treatment of the move counter. During
proposal, a blessed loss, where a draw rule can rescue the losing side,
cannot support a clock-independent guarantee. We count it as a loss
when choosing moves, and count a cursed win as a win. This can discard
some valid strategies but keeps the target independent of the clock.
The checkers do not use any of these hints.

A partial move stream is a restart point. To resume, supply it as
the last input to `propose` and direct output to a different file.
The program replays the prefix and rebuilds its frontier before asking
for any more table labels. A partial stream is never a certificate.
