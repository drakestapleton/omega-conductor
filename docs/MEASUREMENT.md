# What a Conductor win measures

Spark CPU replay, 13 December 2026 UTC. Historical reference commit
`150ca650d7a344d8b40e41ee427c6ba2179d865e`. The evaluation inputs
were already in use before this audit. The results below are replays.
The selection rule, labels and interventions were already known.
No new capability was registered, and no earlier live record was edited.

## Separate the outcomes

| Level | Required observation | Scope here |
|---|---|---|
| 1 | Target logit strictly exceeds the specified rival | M3, M4, M7, M8 |
| 2 | Target is the first maximum across the whole vocabulary | M3, M4, M7, M8 |
| 3 | Generated continuation agrees with the intended sequence | Only a short operator spelling probe in M7 |
| 4 | The model terminates on its own at the correct point | Open |
| 5 | Generated source compiles unchanged | Open |
| 6 | Independent execution satisfies the specification | Open |
| 7 | Fresh formulations, inputs and families transfer | Open |
| 8 | Previously correct behavior survives the intervention | Some observed regressions. Broader retention remains open. |
| 9 | An independent verifier accepts a frozen result | Open |

Each level needs its own evidence. A target can outrank a rival while
another token wins. A top token can spell only part of the intended word.
A program can compile and still implement the wrong function.
In particular the existing four cross-domain composites in M5 came from
filtering for successful composite outcomes and then finding failed
individuals. Report them as four witnesses. A future prospective test
must freeze the denominator before evaluating.

## Reproduce the routing comparison

Run the [public checks](../README.md) from the repository root. The
[metrics program](../om/engine/conductor_metrics.om) joins [pass](../data/m3_pass.tsv),
[matrix](evidence/m3_collective_matrix.tsv) and [routes](evidence/m4_routes.tsv).
It checks row order, IDs, splits, domains, model keys, the target and
rival, the identity alias, distinct active ordinals and rival coverage.
It parses the loss and margin fields for shape and the two fusion flags
for type. It makes no claims about those quantities. File authentication
comes from the repository manifest. The in-memory field hashes serve
only to check joins. The program reconstructs decisions from the recorded
routes. It does not rerun or tune the router.

The optional fourth argument is the raw M3 logit cache. This checks
all 132 × 18 × 4,096 = 9,732,096 binary64 values for finiteness, rescans
the maximum with lowest-ID tie breaking, recomputes each strict rival
decision and rejects missing or trailing bytes. The table-only run and
the raw run must produce the same [52-row report](evidence/measurement/routes.tsv).

| Test policy | Model index | Rival wins / 66 | First-token hits / 66 | Rival gained, lost | First gained, lost |
|---|---:|---:|---:|---:|---:|
| Parent | 0 | 31 | 1 | 2, 14 | 0, 7 |
| Fixed by calibration rival wins | 5 | 43 | 8 | 0, 0 | 0, 0 |
| Fixed by calibration token hits | 14 | 39 | 7 | 7, 11 | 3, 4 |
| Best individual chosen on test | 6 | 47 | 9 | 9, 5 | 4, 3 |
| First routed specialist | — | 46 | 7 | 7, 4 | 1, 2 |
| Any of first two | — | 50 | 10 | 9, 2 | 2, 0 |
| Any of first three | — | 51 | 10 | 9, 1 | 2, 0 |
| Any active specialist | — | 59 | 16 | 16, 0 | 8, 0 |

All gains and losses use the same fixed calibration-rival winner.
The calibration and test sets contain 66 problems each. Select the
lowest active model index in a tie. Specialist index equals ordinal
plus one. Ordinal 14 (index 15) is the verified identity alias.
The best-on-test specialist is retrospective. The last three rows
give coverage and require oracle access to recognize success. On 50
test prompts no active specialist offered the right first token.
This upper bound applies to choosing one of their individual top tokens.
It does not bound logit composition, another model or a new edit.

## M7, replay of known interventions

The [32-token replay](evidence/measurement/m7-replay.txt) preserves the
historical prefix cap. The [128-token replay](evidence/measurement/m7-uncut.txt)
admits the full prompts here. These are three separate experiments.

| Comparison | N | Rival before → after | Rival gained, lost | Token before → after | Token gained, lost |
|---|---:|---:|---:|---:|---:|
| Ordinal 0 → centroid router | 66 | 35 → 46 | 14, 3 | 1 → 8 | 7, 0 |
| Naive → corrected pair 7 and 8 | 66 | 37 → 42 | 13, 8 | 4 → 7 | 3, 0 |
| Known ADD row | 8 | 0 → 5 | 5, 0 | 0 → 0 | 0, 0 |
| Matched MUL cases | 8 | 8 → 8 | 0, 0 | 0 → 0 | 0, 0 |

The replay centroid router differs from the historical M4 route list.
The pair repair recovers 13 of 21 breaks and loses eight other rival
wins. Its original normalization uses the gain of ordinal 7 while the
dominant residual comes from 8. The gain-8 sensitivity run has the same
aggregate counts. Neither test establishes per-prompt equivalence.

The edit uses the existing neuron 1178 and scale 18.309929. The child
must exit successfully and the edited pack must have the pinned FNV-1a payload checksum,
unchanged boundaries outside the header checksum and target row, and
valid original zero projections and gain. Of the 3,072 row bytes plus
eight checksum bytes, 3,067 differ. The separate full lab replay
reselects the neuron, runs the original comparisons and checks rollback.

On CK02, space plus `add` is ID 2588. Space plus `mul` is IDs 287
and 305. ID 287 alone means space plus `m`. We let each model generate
up to five unrestricted greedy tokens. We expand the BPE pieces and
require the four intended bytes followed by a word boundary
(the fifth byte must fall outside the BPE word class and underscore).
Neither model spelled a requested operator in 16 tries. In the trace,
groups 0 and 1 are ADD and MUL, group 2 is the eight M7 controls.
4096 pads positions after termination and is outside the vocabulary.
One control had 33 tokens. Removing truncation changed the exact
residual matches from seven to eight of eight. All eight control
argmaxes matched in both cases. The original lab used 16 controls
and a different context. Do not pool those results.

## M8, replay across two foundations

On 24 prompts, all 98,304 logits matched between the CK02 parent and
its dormant suffix. All 98,304 differed under the active control.
M8 then derives separate projections for a known task on two spines.
M8 uses one first-token decision per problem. It does not establish the
operator spelling or the successful execution of a function.

| Spine | Rival before → after / 16 | First before → after / 16 | Controls same top token / 8 at 32 | At 128 |
|---|---:|---:|---:|---:|
| CK02 | 8 → 14 | 0 → 4 | 6 | 7 |
| Looped CK03 | 9 → 15 | 0 → 7 | 8 | 8 |

CK03 encodes each candidate in one token. The naive weight copy
had nine rival wins and zero first-token hits. The two derived
mechanisms agreed on 13 of 16 pair decisions. In the [original cap](evidence/measurement/m8-replay.txt)
run there were two cropped encodings. In the [full-prefix run](evidence/measurement/m8-uncut.txt)
there were none. One CK02 control still triggered and changed prediction.
The emitted `first_token_hits` field lists counts in baseline, derived
and, where present, naive order. Slashes in that field separate counts.

## Admission and failure modes

The two replay binaries have no network client, registration path
or permission to promote. They emit measurements on standard output.
Logging a failed trial preserves information without asserting a capability.
The M7 child writes only a temporary derivative in the sandbox.

* A complete measured failure returns 76. All four expected runs return
  76. A panel labeled `INSUFFICIENT_EVIDENCE` is not a pass.
* Clean local counters would return 77 for independent verification.
  No independent acceptance is inferred from this code.
* Malformed inputs, failed children and stale files have separate
  nonzero exit statuses. A consumer must require a complete report,
  matching hashes and the expected status. No partial output is a verdict.

Counters must show strict gains where required and no losses. Cropped
inputs or failed controls also block admission. M7 checks spelling,
residual bit equality and argmax preservation. M8 rejects a control
activation even if the best token stays the same. The [Lean model](../proofs/Measurement.lean)
proves the gain and loss identities for lists of paired decisions,
the risk of equal totals, the prefix distinction and row endpoints.
It assumes decoded observations. It does not verify the file parser,
floating-point kernels or the external authorizer.

## Optional full CPU replay

After the public checks, verify [the asset list](evidence/measurement/models.sha256)
relative to your home directory. There are 30 pre-existing local files.
The paths mirror the original lab. Supply the exact versions locally.
This repository neither downloads nor distributes model or token files.
A public clone alone can reproduce the table audit, compile the programs
and run the proof checks. Recomputing model outputs requires those assets.

On a host with unprivileged bubblewrap and adequate tmpfs space, run from
the repository root under an available CPU reservation.

```sh
timeout --kill-after=10s 1200s nice -n 19 bash tests/replay_offline.sh all
```

The script creates an empty namespace with no network and exposes
the listed assets read-only. It maps the historical paths inside that
namespace only. It compares the identity and lab reports including
rollback, then regenerates the entire matrix and checks [four cache
hashes](evidence/measurement/caches.sha256). It checks the raw-vocabulary
audit, exercises refusals and compares four offline reports. It ignores
only the two variable wall times in the schedule receipt. All other
checked bytes must match. It drops the private temporary artifacts on
exit. Running the old lab or matrix executable directly on its original
host can overwrite paths there. Use the isolated script for replication.

For a partial replay, `core` and `matrix` run their respective portions.
With verified pre-existing M3 caches set `CONDUCTOR_CACHE` to the directory
containing their `data` and `build` folders. Then `refusals` and `offline`
can run on their own. All modes verify asset checksums first.

## Toolchain and checks

The release uses the [repository compiler](../PIN). Each changed executable
was also compiled with the Omega Harness pin
`34d611ca0415eab1728d3234911d90e74af17ba9ab0c581d559f48274d7ca6d3`.
[Program hashes](evidence/measurement/programs.sha256) cover the release
build. The [Harness hashes](evidence/measurement/harness.sha256) cover
the six additional builds. Each generated binary was compared with its
own compiler's output. Reordering declarations and extracting smaller
kernel functions change machine code. The two sets of binaries are
compared by their outputs.

The measurement test checks malformed input as well as exact positive
output. Cases include truncated and extended tables, a duplicated ID,
incorrect join keys or split, identical target and rival, forged hit
flags, repeated or dormant routes, incorrect coverage, a bad binary
header, an incorrect maximum and a NaN. The offline test also requires
the M7 run to abort before verdict on a missing trunk, a stale derivative
or a failed child. The new proof audit uses Lean 4.36.0, the recorded
[axioms](evidence/measurement/axioms.txt) and three intentionally false
statements. The negative file must produce exactly three refutations.

### Measurement proof audit

```text
lean_version: 4.36.0
declarations_checked: 11
sorry_count: 0
native_decide_count: 0
axioms: [propext, Classical.choice, Quot.sound]
broken_model_controls: 3/3 refuted (REFUTED_AS_EXPECTED)
```
