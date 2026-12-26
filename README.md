# Omega Conductor

Omega Conductor measures and schedules neural suffixes on an eight-layer
foundation. It can reuse the shared computation, skip a verified identity
suffix, compare routes and replay reversible changes to a dormant layer.
The experiments use OLLMSP01 suffix layers. Results for post-trunk OLLMSP02
strands require separate evaluation.

**The router chose a specialist whose highest-scoring token was correct
on 7 of 66 test prompts.** Its target beat a designated rival on 46.
The individual selected by calibration rival score got 8 and 43,
respectively. A full replay of the previously selected row-1178 change
increased rival wins from 8 to 13 out of 16. Neither model generated
the requested operator on any of those 16 prompts.

[Inspect the evidence and replay instructions](docs/MEASUREMENT.md) ·
[Compare all specialist choices](docs/evidence/measurement/routes.tsv) ·
[Review the actual greedy decisions](docs/evidence/measurement/m7-uncut.txt)

## Check the public evidence

Use Linux AArch64, the seeded compiler listed in [PIN](PIN),
Lean 4.36.0 and the Omega inspector. The commands below need no
checkpoints, Cortex access, GPU or network. Set `OMC` if the pinned
compiler lives elsewhere. Set `LEAN` to the Lean executable if needed.

```sh
sha256sum --quiet -c docs/evidence/SHA256SUMS.txt
sh build.sh all
sha256sum --quiet -c docs/evidence/measurement/programs.sha256
for f in om/core/*.om om/engine/*.om build/*.om; do omega-inspector scan --strict "$f" || exit 1; done
bash tests/test_measurements.sh
bin/conductor-metrics data/m3_pass.tsv docs/evidence/m3_collective_matrix.tsv docs/evidence/m4_routes.tsv
```

The latest versions of `conductor-recurse` and `conductor-immortal`
perform offline measurements only. Both reject the recorded candidates.
Even a clean diagnostic run would still require independent verification.
Some historical tools, including `conductor-score`, can write to a
live Cortex. The checks above never run those tools.

## Results and limits

| Experiment | Observation | Evidence |
|---|---|---|
| Identity and scheduling | Ordinal 14 has zero attention and feed-forward output projections with matching final gain. Skipping its suffix saved three loads (49 to 46) and 42,494,976 payload bytes at three prompt slots. Both streams had the same SHA-256. | [Identity](docs/evidence/core-identity-audit.tsv), [schedule](docs/evidence/core-stepA-schedule.md), [parity](docs/evidence/core-ollm-parity.txt) |
| Dormant feature | The lab selected neuron 1178 by probing. A single 3,072-byte output row and the pack checksum changed. ADD beat its rival on 5/8, MUL on 8/8. Reversing the edit reproduced the file. ARRAY_PUT traded three wins for three losses. | [Probe](docs/evidence/substrate_stepB_probe.md), [original rival scores](docs/evidence/substrate_stepCD_results.md) |
| M3 and M4 | The full matrix covers 132 problems × 18 models. On test, at least one active specialist won the rival comparison on 59/66 and produced the desired top token on 16/66. Such coverage requires access to outcomes. | [Matrix](docs/evidence/m3_collective_matrix.tsv), [format](docs/evidence/m3_cache_format.md), [routing](docs/evidence/m4_router.md) |
| M5 composition | Gated composition had 45/66 rival wins and naive composition 38/66. Four cross-domain witnesses were selected after observing outcomes. | [Method](docs/evidence/m5_composition.md), [interference](docs/evidence/m5_interference.tsv) |
| M6 optimization | The measured streaming schedule reduced loads. Routing to one specialist also changes which answers can be produced. Timing the loads alone leaves out neural decoding. | [Cost experiment](docs/evidence/m6_optimizer.md) |
| M7 replay | Reproduces a specified route repair, a pair correction and the already discovered neuron, scale and direction. The first two comparisons lost previous rival wins. The third gained no full-vocabulary hits. | [Measured rejection](docs/evidence/measurement/m7-replay.txt), [original account](docs/evidence/m7_recursive_loop.md) |
| M8 transfer | All 98,304 parent and dormant logits matched on 24 prompts. Two separately calibrated projections improved discrimination. A control prediction changed on CK02 even with full prompts. | [Measured rejection](docs/evidence/measurement/m8-uncut.txt), [original account](docs/evidence/m8_substrate_independence.md) |

Identity elimination assumes the specified residual architecture, finite
intermediates and compatible signed zeros. A zero times a nonfinite value
can produce NaN. Adding zero can change the sign bit of a zero.
The [proofs](proofs/) cover explicit mathematical models, including these
failure cases. [Measurement.lean](proofs/Measurement.lean) adds counting,
token-prefix and file-offset laws to the [original proof suite](proofs/PROOF_RECEIPT.md).

### Shared margin and rollback proofs

[WeightMargins](proofs/bridges/WeightMargins.lean) checks the solved projection
condition at row 1178 and a complete co-trigger bound. It imports the Principia
role-edit and signed-residue results together with the Helix interference model.
Run `bash tests/test_weight_margins.sh` with a local Principia Git repository.
The [proof receipt](docs/evidence/weight-margins.md) gives the source pins,
exact assumptions and a reproducible dependency check.

### Measurement proof audit

```text
lean_version: 4.36.0
declarations_checked: 11
sorry_count: 0
native_decide_count: 0
axioms: [propext, Classical.choice, Quot.sound]
broken_model_controls: 3/3 refuted (REFUTED_AS_EXPECTED)
```

## Source map

* [Core](om/core/) contains inference, BPE, file I/O, pack checks, the lab
  and the matrix producer. The build assembles declarations before functions.
* [Engine](om/engine/) contains the router, composition, scheduler,
  [historical Cortex client](docs/evidence/engine-cortex-score.md),
  metrics and replays. The two replay programs share `replay_math.om`.
* [Data](data/) contains public manifests and historical diagnostics.
  The source tree holds no external model weights or large caches.
* [Tests](tests/) includes malformed-input checks, negative proof controls
  and optional isolated CPU replays. The [protocol](docs/MEASUREMENT.md)
  identifies the required local assets.

## License

[MIT License](LICENSE) for first-party software and bundled docs · [Notice](NOTICE). Other items retain their original terms.
