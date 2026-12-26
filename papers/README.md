# Research papers

These working papers describe experiments conducted in Antichess Lab. They have not been peer reviewed. Each paper separates measurements from conclusions and links to the underlying evidence.

| Paper | Research question | Evidence |
|---|---|---|
| [Search architectures](architectures.md) | When do CPUs, GPUs and hybrid search reach a verified proof fastest? | [Proof benchmarks](../bench/PRESSURE.md) |
| [Search methods log](methods-log.md) | Which changes transfer across openings? | [Paired runs](../bench/transfer/) |
| [Learning from exact endgames](neural.md) | Can predictions guide proof search? | [Training](../bench/neural/), [move ordering](../bench/guidance/), [job scheduling](../bench/learn-cost/) |
| [Scheduling and proof reuse](search-methods.md) | Can forced moves collapse duplicate proof jobs? | [CUDA sample](../bench/c4gpu/leaves/), [opening reductions](../bench/c4gpu/early/) |
| [Exact endgames](endgames.md) | Which classes can be solved at scale, and how do promotion and move limits affect play? | [Table data](../data/), [endgame studies](../bench/endgame-study/) |
| [Proof coverage after 1.c4](c4.md) | How far do forced captures and shared subproofs take us toward solving a first move? | [Certificates](../bench/c4root/plus/), [branch studies](../bench/README.md) |
| [1.c4 campaign checkpoint](c4-campaign.md) | Which branches closed and which defenses still matter? | [Independent replay](../proving-c4/), [third Swiss checkpoint](../bench/knight/third/) |

The [technical reference](reference.md) collects command-line details and historical experiments. The [experiment index](../bench/) groups individual studies by research question. See [verification and contribution guidance](../CONTRIBUTING.md) before rerunning large experiments.
