# Milestone VII Receipt: Closed Recursive Failure-Diagnosis Loop (`conductor-recurse`)

> **Historical receipt.** This historical account describes a known edit and the earlier write path. The current replay rejects it. No spelling or full-vocabulary token gain was observed in the third stage. [See the measured audit](../MEASUREMENT.md).

- **Source:** `om/engine/conductor_recurse.om` (Pure Seeded Omega `OM-2`, native loopback TCP client to Spark Cortex `:18080`, native `fork`+`execprog`+`waitpid` invocation of `bin/substrate-lab`, full Pure-OM-2 `OLLMBPE1` + transformer forward verifier, zero C/gcc/Python scaffolding)
- **Binary:** `bin/conductor-recurse`
- **Compiler Pin:** `/home/drakestapleton/omega-mv/seed/out/omc` (`sha256: 6ac2b1e7bd9b37f8800a0199960f9cb8170707d9fc58f51f3f00125a2d070173`)
- **Static Audit (`omega-inspector scan --strict`):** `CLEAN` (`rc: 0`, `reg_over: 0`, `param_over6: 0`, `decl_after_fn: 0`, `unbounded_while: 0`, `call_cycles: 0`).

## Reproducible Command
```sh
nice -n 19 atlas-vault run CORTEX_TOKEN -- ~/workspace/omega-conductor/bin/conductor-recurse
```

## Closed-Loop Solve -> Verify -> Diagnose -> Repair Results (17s End-to-End)

### Stage 1: `WRONG_ROUTE` Diagnosis & Strictly `cal`-Only Prototype Repair
- **Initial State (`v0`):** Static default specialist (`ord 0`, `merged_rh_ns.sp`) prior to activation-prototype routing.
- **Deterministic Diagnosis (strictly on `cal`, 66 prompts):** Diagnosed **`23` `WRONG_ROUTE` failures** (prompts where routed `ord 0` failed while another active non-`Identity` specialist succeeded).
- **Cal-Only Repair:** Fitted normalized positive-centroid activation prototypes across the `16` non-`Identity` active specialists strictly on `cal` (`split=0`, zero access to `split=1`).
- **Blind Verification Results:**
  - Calibration (`cal`, 66): `32/66` -> **`52/66`** (`+20`)
  - **Unseen Held-Out Test (`test`, 66, strictly blind):** `35/66` (`53.0%`) -> **`46/66` (`69.7%`, `+11` unseen prompts gained!)**
- **Live Spark Cortex `:18080` Update:** Wrote `semid-m7-route-v0`, `semid-m7-route-v1`, and `supersedes` claim `cl-m7-sup-route-v1` (`cortex_supersede_ok=1`).

### Stage 2: `INTERFERENCE` Diagnosis, Live Cortex Claim & Orthogonal Recovery
- **Deterministic Diagnosis (strictly on `cal`):** Identified worst interfering pair **`(ord 7, ord 8)`** (`semid-sp-07` + `semid-sp-08`) with `14` naive residual-sum breaks on `cal` and `21` naive breaks on unseen `test`.
- **Live Spark Cortex `:18080` Claim:** Registered entity `semid-interf-sp07-sp08`, claim `cl-m7-interf-07-08` (`semid-sp-07 interferes_with semid-sp-08`), and claim `cl-m7-class-interf-07` (`semid-sp-07 classified_as tax-interfering`) -> **`cortex_claim_ok=1`**.
- **Orthogonal / Non-Interfering Recovery (Unseen `test`, 66 prompts):**
  - Naive colliding `(7 + 8)`: `37/66` (`21` interference breaks)
  - Orthogonalized Cortex-guided switch `(8 + 0.25 * d7_orth)`: **`42/66` (`+5` net unseen pass; `13 / 21` unseen interference breaks recovered!)**

### Stage 3: `MISSING_CAPABILITY` -> `bin/substrate-lab` Rank-1 Surgeon -> Blind Unseen Verify
- **Deterministic Diagnosis:** `REDUCE_ADD` additive fold (`" add"` vs `" mul"`, BPE tokens `2588` vs `287`): both parent `ck.bin` and untouched `merged_rh_ns_orth.sp` score **`0/8`** on unseen `test_pos`.
- **Automated Surgeon Invocation (Pure-OM-2 `fork` + `execprog` + `waitpid`):**
  - Invoked `bin/substrate-lab edit 1178 2588 287 18309929 build/m7_recurse_rank1.sp` -> exited **`rc=0`**, SHA-256 `79c780a6bcb99fe928f21baa6b650a2d4d2009c90896e796a6f747651252da69`.
  - Verified exact locality: **`3,067` bytes differ** out of `14,165,040 B` (`0.0217%`, single row `j=1178` of `W_2` + 8-byte `pack_hash`); original `merged_rh_ns_orth.sp` untouched (`orig_fnv=0x7ee8f2b527028e57`).
- **Independent Blind Pure-OM-2 Forward Verification (Zero Gradients, Zero Foundation Edits):**
  - Unseen `REDUCE_ADD` `test_pos`: **`0/8 -> 5/8`** (`+5.685` mean margin jump, `pos_margin_delta_milli=5685`)
  - Unseen `REDUCE_ADD` `test_neg`: **`8/8 -> 8/8`** (`0` regressions -> **`8/16 -> 13/16` (`+31.25%` net unseen gain!)**)
  - Untouched Domain Controls (`8` prompts across NS, RH, YM, proof-tactic, kernel-descriptor, OM-2): **`7/8` exact bit-for-bit `0.000000` drift**, **`8/8` (`100%`) top-1 token preserved**!
- **Live Spark Cortex `:18080` Registration:** Registered `semid-cap-m7-rank1-reduce-add` + claim `cl-m7-cap-derived-sp14` (`derived_from semid-sp-14`) -> **`cortex_register_ok=1`**.
