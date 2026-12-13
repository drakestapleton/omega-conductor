# Omega Conductor Weight-Surgery Ancestry Bridge Receipt

**Verdict:** `PROVED (axioms: subset of [propext, Classical.choice, Quot.sound])` for `proofs/WeightSurgeryAncestryBridge.lean` (`26` exported kernel-checked bridge theorems: `20` positive + `6` broken-model negative controls `neg_ctrl_*`; `44` total `theorem` declarations including `18` algebraic helper lemmas).

## What This Unlocks

Instead of leaving the connections between Principia Papers #64, #300, #588, Cortex M1 (`Interference.lean`), and `omega-conductor` as informal `basis=thematic` notes, `proofs/WeightSurgeryAncestryBridge.lean` checks every algebraic link directly inside the Lean 4.36.0 kernel with zero external dependencies. Any fresh clone can re-check the full bridge in seconds with `lean -DwarningAsError=true proofs/WeightSurgeryAncestryBridge.lean`.

## Formal Ancestry Edge Coverage (`om4d2_weight_surgery_ancestry.tsv`)

| Ancestry Edge | Formal Theorems in `proofs/WeightSurgeryAncestryBridge.lean` | Lines | Status |
|---|---|---|---|
| `paper:paper588 -> conductor:rank1-row1178` (`doi:10.5281/zenodo.25129951`) | `paper588_orth_proj_annihilates_protected`, `paper588_rank1_residual_delta`, `paper588_zero_grad_rank1_protected_zero_drift`, `paper588_dormant_zero_collateral`, `paper588_rank1_margin_shift_exact`, `paper588_rank1_closed_form_strict_flip`, `paper588_row1178_byte_offset_exact` | L248-L316 | `FORMALLY_PROVED` |
| `cortex:m1-interference-lean -> conductor:proofs-lean4` (`Interference.lean#L249`) | `m1_cpatch_rollback_involution`, `conductor_rank1_algebraic_involution`, `conductor_zeroRow_involution`, `bridge_cpatch_to_conductor_row_rollback` | L344-L420 | `FORMALLY_PROVED` |
| `paper:paper64 -> conductor:proofs-lean4` (`doi:10.5281/zenodo.24729385`) | `paper64_cotrig_bound_nonneg`, `paper64_dot_ge_neg_cotrig`, `paper64_conductor_multi_rank1_margin_safe`, `paper64_orthogonal_zero_cotrig` | L428-L511 | `FORMALLY_PROVED` |
| `paper:paper300 -> conductor:proofs-lean4` (`doi:10.5281/zenodo.24807457`) | `paper300_rns17_all_eisenstein_primes`, `paper300_rns17_modulus_gt_2_122`, `paper300_rns_exact_equality_zero_ulp`, `paper300_rns_signed_margin_order_preserving` | L528-L563 | `FORMALLY_PROVED` |
| `he:weight-surgery-ancestry-bridge` (Conductor half) | `conductor_weight_surgery_ancestry_unified` | L570-L591 | `FORMALLY_PROVED` |

## Audit Summary (2026-11-28 Lean 4 Floor)

- File: `proofs/WeightSurgeryAncestryBridge.lean`
- SHA-256: `47957f2fe53cf758abc87a6c03b04b501db2630371d0169f1fd4a7a044744c17`
- Lean Toolchain: `Lean (version 4.36.0, aarch64-unknown-linux-gnu, commit 611c117bfaf7b7ae1cfcf246ce6fba31e8f509e9, Release)`
- Command: `timeout --kill-after=10s 120s ~/.elan/bin/lean -DwarningAsError=true proofs/WeightSurgeryAncestryBridge.lean` (`rc=0`)
- sorry_count: 0
- native_decide_count: 0
- axioms: [propext, Classical.choice, Quot.sound]
  (`6` use `[]`, `2` use `[propext]`, `10` use `[propext, Quot.sound]`, `8` use `[propext, Classical.choice, Quot.sound]`)
- broken_model_controls: 6/6 refuted (`REFUTED_AS_EXPECTED`)
  1. `neg_ctrl_unprojected_edit_corrupts_protected` (L601): unprojected active edit corrupts protected readout (`16 != 10`) -> `REFUTED_AS_EXPECTED`
  2. `neg_ctrl_cotrig_exceeds_margin_flips_sign` (L612): co-trigger leakage `5 > 3` flips margin negative (`-2 <= 0`) -> `REFUTED_AS_EXPECTED`
  3. `neg_ctrl_rns_under_ranged_aliases_margins` (L621): modulus `M = 17` aliases `5 != 22` -> `REFUTED_AS_EXPECTED`
  4. `neg_ctrl_mismatched_cpatch_breaks_rollback` (L627): stale weight breaks CPATCH rollback -> `REFUTED_AS_EXPECTED`
  5. `neg_ctrl_wrong_row_zero_fails_reversibility` (L635): zeroing wrong row leaves nonzero residual -> `REFUTED_AS_EXPECTED`
  6. `neg_ctrl_non_eisenstein_prime_rejected` (L647): prime `5 % 3 = 2 != 1` fails Eisenstein check -> `REFUTED_AS_EXPECTED`

## Regression & Build Checks

- `sh build.sh all`: 10/10 Pure-OM-2 binaries built cleanly (`rc=0`).
- `LEAN=~/.elan/bin/lean bash tests/test_measurements.sh`: `matrix and malformed input checks passed` + `measurement proof and all three broken statements checked` (`rc=0`).
- All 6 Lean proof modules (`IdentityElimination.lean`, `ScheduleBound.lean`, `Rank1Locality.lean`, `OptimizerAndComposition.lean`, `Measurement.lean`, `WeightSurgeryAncestryBridge.lean`): 6/6 PASS under `lean -DwarningAsError=true`.
- GPU scope: `NOT_RUN` (pure mathematical / CPU proof verification milestone).
