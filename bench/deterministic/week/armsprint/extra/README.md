# Two further refutations after 9.Rxh2

The [earlier cut](../nh6/) has seven unchecked ninth moves for Black.
This supplement covers **9...a6 10.b4** and **9...e6 10.Rh4**. The
latter forces 10...Qxh4. White then plays 11.Na3. After 11...Qxa4,
12.Nb1 sends the knight back. One demanding branch continues
12...Qxc6 13.Rxa7.

| Reply | Pilot histories | First limit | Completion steps | States | White decisions | Max plies |
|---|---:|---:|---:|---:|---:|---:|
| 9...a6 | 3,042 | 18,000,000 | 21,129,341 | 4,690,517 | 2,954,081 | 182 |
| 9...e6 | 12,335 | 23,700,000 | 37,828,222 | 6,591,040 | 4,087,315 | 206 |

Both first attempts exhausted their completion budgets. We reused the
same four-piece plans, increased the completion limits and replayed
both complete strategies. The 3-piece searches at 18.5M and 18.1M
slots respectively had failed to find usable plans. The archives
verify White wins on the two histories without table lookups.

## Replay

From the repository root, reuse the White graph verifiers built for
[the earlier route](../nh6/) and a new directory. For example, after
the commands in that directory's README, run

```sh
d=$week/armsprint/extra
bash "$d/replay.sh" "$t/white" "$t/extra"
```

The new replay checks that each history was a gap there, reconstructs
the decisions and invokes both verifiers. The [remaining five](open)
are defined relative to these two packages. Results elsewhere can
reduce this list. Nothing here settles 3.a4 or 1.c4.

The [search instructions](../nh6/#reproduction) work with `d` set
to this directory. The same schemas are used for `requests` and
`measurements.tsv`. The failure log gives UCI suffix, search stage, cutoff,
budget, proof number, disproof number, expanded nodes, slots used,
elapsed seconds and peak RSS in KiB. Dashes are inapplicable fields.
The separate 9...Ba6 experiment illustrates the risk of reversing an
unsuccessful search. A 4-piece, profile 16, scale 3 pilot targeted
at Black returned zero for the White side to move. Its
[counter](../../recovery/strike/ten-g3/pilot/counter/) proposal had
4,566 leaves including 1,628 excluded edges. Completion stopped on a
missing or adverse table label. We count no result from that proposal.

Append each suffix to the [9.Rxh2 history](../nh6/key). The pilot
rows sought a White win with `PILOT_SIGN=1` immediately after a Black
move and `-1` immediately after a White move. The last two columns give
profile and scale. The finish rows reuse the corresponding pilot plans.
