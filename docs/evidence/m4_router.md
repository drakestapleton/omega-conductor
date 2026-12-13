# Milestone IV Receipt: Deterministic Semantic Router (`conductor-route`)

> **Historical receipt.** The ranks below refer to chosen specialists. All listed successes use the designated rival. The first route produced the correct top token on 7/66 test items. [See the measured audit](../MEASUREMENT.md).

- **Source:** `om/engine/conductor_route.om` (Pure Seeded Omega `OM-2`, zero C/gcc/Python scaffolding)
- **Binary:** `bin/conductor-route`
- **Compiler Pin:** `/home/drakestapleton/omega-mv/seed/out/omc` (`sha256: 6ac2b1e7bd9b37f8800a0199960f9cb8170707d9fc58f51f3f00125a2d070173`)
- **Static Audit (`omega-inspector scan --strict`):** `verdict: CLEAN`, `rc: 0`, `reg_over: 0`, `param_over6: 0`, `decl_after_fn: 0`, `unbounded_while: 0`, `call_cycles: 0`.

## Protocol & Zero-Leakage Controls
- **Inputs (`O_RDONLY`):** `data/h_in_cache.bin` (`132 x 384` f64 Layer-8 boundary representations `h_in`), `build/m3_trunk.bin` (split metadata: `66` `cal` prompts `split=0` vs `66` unseen held-out `test` prompts `split=1`), `data/m3_logits.bin`, and live Spark Cortex (`127.0.0.1:18080`, space `omega-conductor-score`).
- **Live Cortex Consultation:** Queried `POST /api/cortex/search` for `Identity` (`CORTEX_SCORE_LIVE=1`), dynamically pruning ordinal `14` (`merged_rh_ns_orth.sp`, `semid-sp-14`) down to `16` active specialists (`IDENTITY_PRUNE_CHECK ord14_routed_count=0`).
- **Strictly `cal`-Only Model Selection:** Ran exact Leave-One-Out Cross-Validation (LOOCV) strictly inside the `66` `cal` prompts (`a0_prior=43, a20_eb=38, a35_eb=39, a50_eb=38, a70_eb=41`, selecting Empirical-Bayes Shrinkage Hybrid `winner_cfg=4`) plus `cal`-only pairwise Jaccard MMR complementarity for ranks `k=2, 3`.
- **Blind Test Evaluation:** During inference on the `66` unseen held-out test prompts (`split=1`), the router reads ONLY the 384-d Layer-8 boundary vector `h_in[p]` (zero labels, zero target/rival tokens, zero test logits).

## Reproducible Command
```sh
atlas-vault run CORTEX_TOKEN -- ~/workspace/omega-conductor/bin/conductor-route
```

## Live Unseen Held-Out Results (`N = 66` Unseen Test Prompts)

| Method / Baseline | Unseen Pass (/66) | Unseen Accuracy (%) | Notes |
|---|---:|---:|---|
| Parent Spine `ck.bin` (`8L`) | 31 | 46.97% | Baseline shared trunk |
| Negative Control: Random Active Top-1 | 40 | 60.61% | Deterministic `splitmix64` random active specialist |
| Mean Active Specialist (16 active) | 40.75 | 61.74% | Average individual specialist |
| **M-IV Blind Routed Top-1 (`k=1`)** | **46** | **69.70%** | **`+15` vs parent, `+6` vs random, `+5.25` vs mean active** |
| Strongest Individual Specialist (`ord 5`) | 47 | 71.21% | Single best specialist on test (`39/66` on `cal`) |
| **M-IV Blind Routed Top-2 Coverage (`k=2`)** | **50** | **75.76%** | **Strictly beats Strongest Individual (`+3`), vs random `48/66`** |
| **M-IV Blind Routed Top-3 Coverage (`k=3`)** | **51** | **77.27%** | **Strictly beats Strongest Individual (`+4`), vs random `50/66`** |
| Collective Oracle Ceiling (16 active) | 59 | 89.39% | Upper bound if any of 16 active specialists passes |

## Exact Specialist Load Bounds & Routing Overhead

| Metric | Measured Value | Baseline / Bound |
|---|---:|---|
| `P=8, C=3` Selective Loads (`k=1`) | **3 loads** | `<= 8` (vs `49` full17-alt, `46` elided16-alt, `136` serial) |
| `P=8, C=3` Selective Loads (`k=2`) | **10 loads** | `<= 16` (`4.6x` fewer than `46`) |
| `P=8, C=3` Selective Loads (`k=3`) | **14 loads** | `<= 24` (`3.3x` fewer than `46`) |
| Full `P=66, C=3` Selective Loads (`k=1 / 2 / 3`) | **36 / 66 / 97 loads** | vs `331` full elided-16 alternating loads (`22` sweeps) |
| Blind Routing Overhead (`66` prompts total) | `5,270,818 ns` | **`79.86 us` (`79,860 ns`) per prompt** |
| Identity Prune Audit (`ord 14` routed) | **0** | `0 / 198` top-3 slots |

- Full per-prompt routing trace saved to `docs/evidence/m4_routes.tsv`.
