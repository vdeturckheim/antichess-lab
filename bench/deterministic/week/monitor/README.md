# Verifying progress after 1.c4 b5 2.cxb5 d6

This monitor covers the [ten third moves](../../../../proving-c4/d6/) left in the public 110-reply baseline. Black is to move after each. A **single verified Black win** against one of the 219 legal replies establishes a win for Black at that third move. A White win at that third move needs coverage of **all** legal Black replies. Neither case settles 1.c4 by itself.

## Run on a worker

Use Linux, Bash, GNU coreutils, flock, gzip and a C++23 compiler. Start at the repository root. The fixture test uses only the checked-in corpus and synthetic checkpoints.

```sh
set -euo pipefail
umask 077
d=$PWD/bench/deterministic/week/monitor
private=$PWD/build/week-monitor
lane=$PWD/build/kd1four/focus/d6-48
mkdir -p "$private"
export TMPDIR=$private
nice -n 18 bash "$d/test.sh"
nice -n 18 c++ -std=c++23 -I. -O3 "$d/monitor.cpp" -o "$private/monitor"
nice -n 18 bash "$d/capture.sh" "$private/monitor" "$lane" "$private/captures"
```

Repeat the last command periodically. An exclusive lock serializes writers to the private destination. The scripts only read the lane. They never acquire worker locks, modify the journal or enqueue tasks. The default resource warnings use 42,000,000 KiB for trees, 95,000,000 KiB for free space and 46,000,000 KiB for available memory. Set MAX_KB and FREE_KB to mirror any worker changes. Stale waves, STOP48 and resource warnings go to stderr. A successful poll with no new wave prints `unchanged`.

Each capture selects the largest numeric wave with a `complete` marker. It checks the gzip stream, split jobs, score counts and keys, scout registration in all.tsv, seed histories, positions and legal degrees through ply seven. Every nonzero claim through that ply must have a matching independently replayed sign and strategy size. The [checker](../../check.cpp) constructs the position from the initial board with prefix repetition and quiet-clock checks. The [composer](../../combine/combine.cpp) makes a second attempt at both parent levels without the worker's strategy size cutoff. Proof numbers, network scores, FEN hits and missing tasks have no game value.

The first pass indexes shallow keys while streaming the journal. Future passes resume at the last newline and reread selected rows by offset. Journal replacement or shrinkage, missing evidence, a lost verified reply, inconsistent signs and damaged local snapshots block publication. A changed joined file can race a checkpoint. Retry on a later completed wave. Leave a previously published snapshot intact when recovering a worker into a new directory.

## Read the results

Resolve `captures/latest` once when reading multiple files. Each snapshot contains headerless TSVs. Signs always refer to the player to move. A positive sign is a win, a negative sign is a loss, zero is unknown.

| File | Fields or contents |
|---|---|
| roots.tsv | Third-move key, sign, legal Black replies, verified White wins, verified Black wins, unknown replies |
| status.tsv | Every seed and legal reply with sign and replay nodes |
| proofs.tsv | Full history key and standalone strategy JSON for each established row in status.tsv |
| closures.tsv | Newly established key, sign, nodes and origin since the previous capture. On the first capture this is the whole baseline |
| gates.tsv | Missing White moves, total White moves, sixth-ply parent, missing seventh-ply key, FEN |
| support.tsv.gz | Verified seventh-ply sibling proofs for unresolved sixth-ply parents |
| health.tsv | Wave, time, disk and memory readings, journal cursor diagnostics and checked row count |
| SHA256SUMS | Local file integrity manifest. The separate wave.sha256 references immutable wave inputs on the worker |

For a gate with one missing move, a positive result on the seventh-ply key gives Black a winning reply. A negative result rules out that reply. Distinct histories may transpose, including en passant. A proof reused for a second history must pass replay there too.

```sh
snap=$(realpath "$private/captures/latest")
(cd "$snap" && sha256sum -c --strict --quiet SHA256SUMS)
awk -F '\t' '$1==1 {print $4}' "$snap/gates.tsv" > "$private/requests"
nice -n 18 c++ -std=c++23 -I. -O3 bench/deterministic/check.cpp -o "$private/check"
nice -n 18 "$private/check" < "$snap/proofs.tsv"
gzip -dc "$snap/support.tsv.gz" | nice -n 18 "$private/check" > "$private/support-checked.tsv"
```

## Recovery and cross-worker reuse

To look up a batch of full UCI histories starting with `x`, use a new, private output path. Request keys may come from any depth. The helper scans the inventory and journal once per batch. It considers matching boards, side to move and en passant state across different move counters. It also checks each immediate parent's certificate for an embedded strategy for the requested move. This can recover a valid strategy even when the individual child has no entry in the journal.

The helper replays every candidate at the requested history and clock, including aliases. Only the best checked strategy per target enters proofs.tsv. The matches.tsv columns are target, source history, source type, verified sign and replay nodes. The source can be a parent if a strategy was extracted from its proof. Rejected attempts and targets without evidence are separate. An unresolved target can have rejected attempts.

```sh
if test -s "$private/requests"; then
    nice -n 18 bash "$d/lookup.sh" "$private/monitor" "$lane" \
      "$private/requests" "$private/lookup-$(date +%s)"
fi
```

To aggregate, copy four **resolved snapshot directories** to a private location. Merge validates manifests, requires disjoint coverage of the ten roots, independently replays strategies, recomputes roots and checks all 229 rows. Different workers can be at different waves. The merged closures.tsv is a baseline.

```sh
nice -n 18 bash "$d/merge.sh" "$private/monitor" "$private/merged" \
    "$private/A" "$private/B" "$private/C" "$private/D"
```

These checks cover sampled waves and requested strategies. A monitor poll can skip intermediate waves. A checksum detects accidental changes but cannot authenticate a malicious producer. Unchanged strategy files may be hard-linked locally. Keep separate backups of the verified books and worker recovery data. The monitor does not preserve deep worker queues, prove every entry in the journal or restore a live lane.

## Feed a separate weekly search

The [week book](../book.cpp) accepts the portable strategy files and verifies them again on import. Point `week` to the directory containing a compiled book executable. Use a private search database outside the lane.

```sh
db=$private/replayed.sqlite
"$week/book" "$db" add < "$snap/proofs.tsv"
gzip -dc "$snap/support.tsv.gz" | "$week/book" "$db" add
"$week/book" "$db" check
```

Retain the original strategy files alongside the database so they can be replayed after a restore.
