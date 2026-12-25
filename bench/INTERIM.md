# Campaign log, 25 December 2026

Starting point [97fbb21](https://github.com/vdeturckheim/antichess-lab/tree/97fbb21)
and [the pressure tests](PRESSURE.md). The research question is which
computations yield checkable antichess knowledge per unit of time.

## First checkpoint

* [Prior art and ranked questions](OPEN-QUESTIONS.md) and [audit](EXTENDED-AUDIT.md)
  separate unknown opening outcomes from known regression challenges.
  The [hard search](hard-search/README.md) reproduced losses after 1.Nf3,
  1.f4 and 1.h4. Three other difficult known losses remain challenges.
* [Branch trials](frontier/README.md) and [proof sharing](frontier/LAYERS.md)
  yield verified continuations below published questions. A continuation
  alone cannot resolve its parent. [Exact small trees](minimum/README.md)
  give a different kind of result, a minimum under a specified cost model.
* [Matched opening runs](frontier/MATCH.md) show the GPU can buy an
  additional verified reply on the deeper set, at substantial extra cost.
  CPU scouting alone matched the hybrid's 143 proofs on the 446-position
  set at four million slots. For [bulk retrograde](five/README.md),
  the GPU earned a wall-time advantage over the multicore reverse graph.
* [Draw study](draw-study/README.md) and [clock study](endgame-study/FIVE.md)
  show why exact rules matter. Distance to termination and distance to
  the next reset answer different questions.
* At this checkpoint 17 homogeneous seven-piece and four eight-piece
  classes have passed the full rank check. The [seven](seven/README.md)
  and [eight](seven/EIGHT.md) reports link raw results and offline proofs.
  The five-piece census has passed halfway. These are material-specific
  enumerations. No claim of first discovery or complete seven-piece
  coverage follows from a public probe returning unknown.

The four GB10 hosts each have 20 CPU cores and roughly 123 GiB usable
unified memory. GPU jobs on each host share a lock. We stage smaller
archives off the low-disk host and retain per-class completion markers.
DeepSeek was already inactive. Concurrent search and verification times
are descriptive. Use the matched trials for hardware comparisons.
