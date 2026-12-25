# Eight-piece public probes

On 25 December 2026 we checked one quiet position per class with seven
identical White men against a single Black man. Both types range over
knight, bishop, rook, queen and non-royal king. [eight.tsv](eight.tsv)
uses the [earlier survey](PRIOR.md) schema. All 25 quiet probes returned
`unknown` at the root and for all 1,283 legal first moves combined. This describes the
public endpoint at the time of the check. It says nothing about the
game-theoretic outcome or who may already have computed it.

## Choosing the diagrams

Start with White on a1 through g1 and Black on g8. If either color
would have a capture on its turn, move White's a1 piece to a2 and the
Black piece to h8. This adjustment applies whenever either type is a
rook or queen. White moves first, with a fresh clock. We verified the
returned move counts and absence of captures locally. No additional
positions were tried to select a preferred outcome.

The first 25 data rows are quiet. The final two preserve the original
[rook](https://tablebase.lichess.ovh/antichess?fen=6r1/8/8/8/8/8/8/RRRRRRR1_w_-_-_0_1)
and [queen](https://tablebase.lichess.ovh/antichess?fen=6q1/8/8/8/8/8/8/QQQQQQQ1_w_-_-_0_1)
controls. In each, White must take Black's last piece on g8 and loses
immediately. For a unique quiet sample per class, filter on
`zeroing_moves == 0`. We reused all five earlier eight-piece observations
and sent 22 additional requests serially with at least three seconds
between requests. To recheck a [quiet example](https://tablebase.lichess.ovh/antichess?fen=7r/8/8/8/8/8/R7/1RRRRRR1_w_-_-_0_1),
run

```sh
curl -fsSG https://tablebase.lichess.ovh/antichess \
  --data-urlencode 'fen=7r/8/8/8/8/8/R7/1RRRRRR1 w - - 0 1'
```

## Why the distinction matters

The [Lichess server dependency lock](https://github.com/lichess-org/lila-tablebase/blob/66cf731a6cb9e39f039499a2c0aa2b3c05b7b24d/Cargo.lock#L2123-L2126)
specifies shakmaty-syzygy 0.28.1. In that release
[antichess inherits a six-piece limit](https://github.com/niklasf/shakmaty/blob/4588149aaa94396330eb196151c97551b0a7599b/shakmaty-syzygy/src/types.rs#L35-L96).
The [probe](https://github.com/niklasf/shakmaty/blob/4588149aaa94396330eb196151c97551b0a7599b/shakmaty-syzygy/src/tablebase.rs#L375-L413)
can search captures one piece beyond that limit, but rejects eight
pieces before that search. The server [probes successors separately](https://github.com/lichess-org/lila-tablebase/blob/66cf731a6cb9e39f039499a2c0aa2b3c05b7b24d/src/tablebases.rs#L115-L133)
and [uses the best successor's category](https://github.com/lichess-org/lila-tablebase/blob/66cf731a6cb9e39f039499a2c0aa2b3c05b7b24d/src/tablebases.rs#L192-L194)
when available. Every quiet first move leaves eight pieces. In the two
controls the sole successor is already terminal. This source behavior
fits both observations. We did not confirm the deployed server revision.
