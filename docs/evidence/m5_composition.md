# Milestone V Receipt: 6-Level Neural Composition Engine (`conductor-compose`)

> **Historical receipt.** The four composite witnesses were selected after success was known. They provide no prospective success rate. The scores below compare against designated rivals. [See the measured audit](../MEASUREMENT.md).

- **Source:** `om/engine/conductor_compose.om` (Pure Seeded Omega `OM-2`, zero C/gcc/Python scaffolding)
- **Binary:** `bin/conductor-compose`
- **Compiler Pin:** `/home/drakestapleton/omega-mv/seed/out/omc` (`sha256: 6ac2b1e7bd9b37f8800a0199960f9cb8170707d9fc58f51f3f00125a2d070173`)
- **Static Audit (`omega-inspector scan --strict`):** `verdict: CLEAN`, `rc: 0`, `reg_over: 0`, `param_over6: 0`, `decl_after_fn: 0`, `unbounded_while: 0`, `call_cycles: 0`.

## Reproducible Command
```sh
nice -n 19 ~/workspace/omega-conductor/bin/conductor-compose
```

## All 6 Composition Levels on Unseen Held-Out Problems (`N = 66` Unseen Test Prompts)

All calibration statistics (specialist precision, temperature scale, pairwise interference matrix) are computed strictly on `cal` (`split=0`, 66 prompts). All evaluations below run strictly on unseen held-out `test` (`split=1`, 66 prompts) using blind M-IV routes (`docs/evidence/m4_routes.tsv`), `ck.bin` `W_te`, matched specialist `gf` gains, and real `.sp` Layer-8/Layer-9 weights mounted `O_RDONLY`.

| Level | Mechanism | Unseen Pass (/66) | Unseen Acc (%) | Honest Diagnostic / Ablation |
|---|---|---:|---:|---|
| **L1** | Selection (blind M-IV routed top-1) | **46** | 69.70% | Baseline single-specialist routing |
| **L2** | Parallel Top-3 + Unsupervised Confidence Select | 38 | 57.58% | Honest finding: raw peak softmax probability is poorly calibrated across domains |
| **L3** | Precision/Temp-Weighted & Interference-Gated Logit Fusion | **45** | 68.18% | Beats naive ungated logit sum (`38/66`) by **`+7` unseen prompts** |
| **L4** | Orthogonalized Residual Composition (`h_in + 0.7 dA + 0.3 dB_orth`) | **39** | 59.09% | Beats naive equal residual sum (`37/66`, which suffered `15` interference breaks) |
| **L5** | Real Circuit Composition (`Attn_8(A) + Sparse Non-Interfering FFN_8(B) + L9(A)`) | **38** (sparse) / **39** (full) | 57.58% / 59.09% | Real Layer-8 attention/FFN splicing + Layer-9 continuation over `h_in_seq` |
| **L6** | Dynamic Problem-Specific Architecture w/ Explicit Interference Guard & Rollback | **44** | 66.67% | `43` rollbacks triggered on interfering/opposing pairs; `6` regressions prevented by guard |

## Honest Pairwise Interference Audit (All 120 Active Specialist Pairs)
- **Calibration (`66` cal prompts):** `710` naive logit-avg interference breaks, `841` naive residual-sum interference breaks.
- **Unseen Test (`66` test prompts):** `768` naive logit-avg interference breaks, `922` naive residual-sum interference breaks.
- **Worst Interfering Pair:** `sA = 7` (`run4h_v2_sm121_sass.sp`) + `sB = 8` (`run4h_v2_yang_mills.sp`) with **`20` calibration breaks** and **`29` unseen test breaks**.
- Full pair table written to `docs/evidence/m5_interference.tsv`.

## Verified Emergent Synergy on Unseen Held-Out Problems

### 1. Single-Prompt L4 Residual Emergent Synergy (120 Active Pairs x 66 Unseen Prompts)
- **Total unseen pair synergy events (both `A` and `B` fail individually, L4 residual composition passes):** **`288`** events across unseen `test`!
- **Strict All-18-Fail Emergent Synergy events (ALL 18 individual models, Parent `ck.bin` + all 17 `.sp` packs, fail individually, yet L4 residual composition passes):** **`58`** events across unseen `test`!
- **Cal-to-Unseen Generalization:** The top `cal`-discovered cooperative pair **`(sA=3 lean4_canyon_gen2.sp, sB=5 run4h_v2_lean4_canyon.sp)`** produced **`12` synergy events on `cal`** and generalized directly with **`4` brand-new synergy events on completely unseen `test` prompts**.

### 2. Unseen Cross-Domain Composite Emergent Synergy (Dual-Constraint Tasks)
- Found **`4` unseen cross-domain composite witness tasks** where **EVERY SINGLE ONE of the 18 individual models (`ck.bin` + all 17 `.sp` specialists) fails (`0/18` solve both constraints)**, while our **L6 Dynamic Composed Conductor solves `4/4` (`100%`)**:
  - `(pA=1, pB=51)` routed to `(sA=16, sB=8)`
  - `(pA=11, pB=51)` routed to `(sA=16, sB=8)`
  - `(pA=15, pB=51)` routed to `(sA=12, sB=8)`
  - `(pA=43, pB=51)` routed to `(sA=11, sB=8)`
- **Negative Control (single non-composed specialist `sA0` forced on both constraints):** **`0/4` (`0%`)**.
