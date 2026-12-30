# The 1...d5 regression

**Avoid 1...d5 as a shortcut to a Black proof of 1.c4.** After
1.c4 d5 2.cxd5 Qxd5, both captures are compulsory and White has 21
legal moves. Our solver proves a Black win against 17 of them. The
[Antichess Solution Explorer](https://antichess.onrender.com/#pgn=c4_d5_cxd5_Qxd5)
credits Taelman with a White win via 3.g4, displayed as `#41`. This
is a useful counterexample to ranking Black strategies by the fraction
of replies covered. A single winning White move defeats the strategy.

The public result and our reproduction have different scopes. We consulted
the explorer for opening choices. All certificates here came from native
search with an empty starting library. The package contains no downloaded
proofs, tablebases or imported position scores. **The White reproduction
is partial.** Nothing here establishes the game value of 1.c4.

## What can be checked locally

The 17 Black wins cover every third move except Qa4, Qc2, Nh3 and g4.
Our four bounded root probes returned no certificate. We followed 3.g4
with White as the search target and obtained the following coverage.

```text
1.c4 d5 2.cxd5 Qxd5 3.g4
├── Qxa2, Qxd2, Qxh1           White wins after each capture
└── Bxg4 4.Qa4
    ├── Qxa2, Qxd2, Qxh1       White wins after each capture
    └── Bxe2 5.Nxe2
        ├── Qxa2               White wins
        ├── Qxd2 6.Qxe8        6 gaps at ply 20
        └── Qxh1 6.Qxe8        3 gaps at ply 20
```

The nine gaps are White-to-move histories under the selected continuations.
An alternative White choice higher in the tree could bypass some of them.
The gaps have no game-theoretic label.

| Retained jobs | Certificates | Proof tree nodes | Expanded | Sum of job timers |
|---|---:|---:|---:|---:|
| Black against White third moves | 17 | 3,089 | 103,798 | 0.031 s |
| White subtrees under 3.g4 | 310 | 261,036 | 106,286,824 | 12.363 s |

These are costs of successfully regenerating selected witnesses on a GB10
CPU. They omit failed exploration, route selection, composition and external
verification. Tree sizes count repeated occurrences. The four failed root
probes alone expanded 104,989,702 nodes. No time to a complete proof or
CPU versus GPU speedup follows from these figures.

## Replay and regenerate

On Linux with a C++23 compiler, SQLite and Zstandard development headers,
from the repository root use a fresh build directory.

```bash
d=bench/deterministic/week/d5
work=$(mktemp -d)
bash bench/deterministic/week/build.sh "$work/bin"
bash "$d/verify.sh" "$work/bin"
bash "$d/regenerate.sh" "$work/bin" "$work/rebuilt" --probes
```

The verifier independently replays each full history through `check` and
`bits`. It expands all legal replies to the chosen White moves, matches
every edge against a proof, a deeper split or a declared gap, and uses
`combine` to close complete parents. A missing proof row or a malformed
certificate fails verification. The two forced captures cannot convert
a partial result into an opening proof.

Regeneration runs `survey` against a fresh database, compares all proof
rows byte for byte and repeats verification. The optional `--probes`
also checks the bounded failures against this engine version. A later
solver finding a new certificate should trigger review of the snapshot.

- `black.tsv.gz` and `white.tsv.gz` pair a full UCI history prefixed with
  `x` and its JSON proof. Each retained root wins for the side to move.
- `choices.txt` gives the histories immediately after the 44 selected
  White moves, beginning with 3.g4. `open.txt` lists the nine gaps.
- `search.tsv` gives history, slot cap, profile, target color (0 White,
  1 Black), expanded nodes and microseconds. Scale is 4 throughout.
- `probes.tsv` stores the raw history, sign, proof and disproof numbers,
  expansions, microseconds, status and candidate move. The first four
  jobs target Black with profile 14 and 26,400,000 slots. The last nine
  target White with profile 0 and 18,600,000 slots. Sign 0 means unknown.
