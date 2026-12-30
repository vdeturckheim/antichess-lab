# Can the nine searches prove a Black win after 2.Qc2?

The archived position **1.c4 Nc6 2.Qc2** remains open. The nine searches
in [prepare.sh](prepare.sh) represent **five alternative plans**. Two
of those plans each need just one more Black certificate. Either one
would suffice for 2.Qc2. The other White second moves after 1...Nc6
would still need their own proofs.

Black's proposed sequence begins **2...f5 3.Qxf5 b5**. White has five
captures. The archive covers four of them, leaving **4.Qxb5**.
One possible Black response is **4...d6**, which forces 5.Qxc6.
Another is **4...Nb4**. In the latter case 5.Qxb4 already loses,
and 5.Qxd7 leaves four choices for Black.

| Black choice | White continuations with Black certificates | Remaining targets |
|---|---:|---|
| 4...d6 | 0/1 | 5.Qxc6 |
| 4...Nb4 5.Qxd7 Nxa2 | 5/6 | 6.Rxa2 |
| 4...Nb4 5.Qxd7 Qxd7 | 17/19 | 6.Na3, 6.Nc3 |
| 4...Nb4 5.Qxd7 Kxd7 | 17/19 | 6.Na3, 6.Nc3 |
| 4...Nb4 5.Qxd7 Bxd7 | 16/19 | 6.Na3, 6.Nc3, 6.g4 |

All targets in **one row** must be Black wins for that plan to work.
The two knight moves after ...Qxd7 and ...Kxd7 lead to different
positions. A White win on any target blocks its own row. A missing
or interrupted search gives no outcome.

## Run from the repository root on Linux

[finish.sh](finish.sh) uses the week CPU tools, GNU coreutils, Bash,
gzip and zstd. It performs no search and reads no worker database.

```bash
d=bench/deterministic/week/recovery
tmp=$(mktemp -d)
bash bench/deterministic/week/build.sh "$tmp/bin"
bash "$d/finish.sh" "$tmp/bin" "$tmp/base"
cat "$tmp/base/coverage.tsv"
(cd "$tmp/base" && sha256sum -c SHA256SUMS)
```

Append up to nine files from the campaign. With a shell variable
`verdict` pointing to an actual worker verdict, the following checks
one new result and requests a nonzero exit if the root remains open.

```bash
bash "$d/finish.sh" --require-root "$tmp/bin" "$tmp/updated" "$verdict"
```

Each input is a gzip file containing exactly one newline-terminated
`history<TAB>JSON` record, as written by [renew.sh](../alternatives/renew.sh).
The full history must be one of the nine entries in `targets.tsv`.
The two CPU verifiers reconstruct the entire prefix and independently
check each strategy. Duplicate histories, malformed data and certificates
for other histories fail. The output directory must be new and its
parent must exist. Invalid input produces no published report. By
default a successfully checked partial report exits zero. With
`--require-root` the same open report exits 3.

## What the frozen baseline verifies

There are **12 distinct strict ancestors** from 2.Qc2 down to the nine
targets. Generating every legal move at each gives **140 child histories**.
Of those, 67 have replayable strategies, with 629,790 tree nodes before
any deduplication between histories. None of the nine targets or twelve
ancestors has a verdict in this baseline. These counts include choices
at different depths and give no estimate of how long the remaining
searches will take.

The [shared archive](../alternatives/share/) supplies 21 relevant
certificates, `queen8` supplies 39, and `full21` supplies seven White
wins among the 21 replies to 4.Qxb5. The 16 `witness19` rows overlap
the shared archive. A positive control independently reconstructs
the White win after **4...a6** from 5.Qxa6. The resulting 781-node
tree improves on the 783-node direct witness. Each overlapping
strategy is replayed before the shortest is selected. Deeper worker
cuts below a target cannot stand in for a verdict at that target.

[combine](../../combine/combine.cpp) processes descendants before
parents. A single losing child proves a win for the mover. A loss
requires a winning child at every legal move. Both verifiers replay
the derived trees. A separate pass recomputes the expected sign of
every parent from its generated children and compares it with the
replayed results.

## Reading the report

- `status` contains `OPEN`, `BLACK_WIN` or `WHITE_WIN` for 2.Qc2.
  Only a checked root produces `root.tsv.gz`. Any reconstructed
  ancestors are available in `ancestors.tsv.gz`.
- `targets.tsv` lists the plan, history and sign. Black moves at
  every target. `routes.tsv` gives the plan, number of Black wins,
  number required and status.
- `coverage.tsv` reports the side to move, legal child count, Black
  wins, White wins, unknowns and parent sign. `children.tsv` lists
  parent, UCI move, child, child sign and certificate size.
- `checked.tsv` lists each accepted history, sign and tree node count.
  Signs refer to the side to move at that exact history. A `1` means a
  win, `-1` means a loss and `?` marks an unknown in the other tables.
- `SHA256SUMS` covers the generated report and any proof archives.
