# Milestone VIII Receipt: Substrate Independence / Immortal Proof (`conductor-immortal`)

> **Historical receipt.** This historical account describes a previous write path. The current offline replay rejects the intervention. First-token accuracy differs from discrimination and a CK02 control changed. [See the measured audit](../MEASUREMENT.md).

- **Source:** `om/engine/conductor_immortal.om` (Pure Seeded Omega `OM-2`, dual native `OLLMBPE1` encoders, `OLLMCK02` + looped `OLLMCK03` + `OLLMSP01` exact f64 transformer forward engine, closed-form dual Ridge mechanism synthesis, native loopback TCP Spark Cortex client, zero C/gcc/Python scaffolding)
- **Binary:** `bin/conductor-immortal`
- **Compiler Pin:** `/home/drakestapleton/omega-mv/seed/out/omc` (`sha256: 6ac2b1e7bd9b37f8800a0199960f9cb8170707d9fc58f51f3f00125a2d070173`)
- **Static Audit (`omega-inspector scan --strict`):** `CLEAN` (`rc: 0`, `functions: 57`, `reg_over: 0`, `param_over6: 0`, `decl_after_fn: 0`, `unbounded_while: 0`, `call_cycles: 0`).
- **Sealed-Benchmark Hygiene:** Mounted Spine 1 (`ck.bin`), `merged_rh_ns_orth.sp`, `ns.sp`, and Spine 2 (`~/.local/opt/ollm/omega-llm-15.8m-om2.ck`, `omega4096.bin`) strictly `O_RDONLY`. Zero reads of any sealed benchmark (`08_final_sealed.tok` untouched).

## Reproducible Command
```sh
nice -n 19 atlas-vault run CORTEX_TOKEN -- ~/workspace/omega-conductor/bin/conductor-immortal
```

## Part (a): Physical Difference / Exact Bit-Level Functional Equivalence (`N_1 != N_2`, 15.8M vs 17.6M)

| System | Parameters | Layers | Payload FNV-1a-64 | Prompts | Total f64 Logits | Bit Mismatches vs `N_1` | Max `|diff|` | Logit Stream FNV-1a-64 |
|---|---:|---:|---|---:|---:|---:|---:|---|
| **`N_1`: Parent `ck.bin` (`OLLMCK02`)** | 15,833,472 | 8 | `0xd55b8e36bcd4c105` | 24 | 98,304 | 0 (ref) | `0.000000` | `0x2d83e3b1ffdfee4d` |
| **`N_2`: `ck.bin` + `merged_rh_ns_orth.sp`** | **17,604,096** | **9** | `0x7ee8f2b527028e57` | **24** | **98,304** | **0** | **`0.000000`** | **`0x2d83e3b1ffdfee4d`** |
| **Negative Control: `ck.bin` + active `ns.sp`** | 17,604,096 | 9 | `0xfd883fb709a1566e` | 24 | 98,304 | **98,304** | nonzero | `0xa4f67c6971f3b654` |

- Proved `N_1 != N_2` (`+1,770,624` parameters, `+14,165,040 B`, `8L` vs `9L`) while `forall x in D_24, N_1(x) = N_2(x)` to every IEEE-754 f64 bit (`0 / 98,304` mismatches), while active `ns.sp` breaks equivalence on `98,304 / 98,304` logits.

## Part (b): Cross-Substrate Mechanism Transfer (`OLLMCK02` -> `OLLMCK03` under ONE Persistent Semantic ID)

- **Capability Transferred:** `CAP_REDUCE_ADD_VS_MUL` (additive fold from `0` -> `" add"` vs multiplicative fold from `1` -> `" mul"`), calibrated strictly on `16` probe prompts (`D_cal`) + `8` disjoint background prompts (`D_bg`), evaluated strictly blind on `16` completely unseen held-out test prompts (`D_test`) + `8` untouched domain controls (`D_ctrl`), with **0 gradient steps** and **0 foundation weight edits**.
- **Distinct Physical Substrates (`N_1 != N_2`):**
  - **Spine 1 (`N_1`):** `ck.bin` (`OLLMCK02`, `8` non-looped layers, arXiv pretraining, `merges4096.bin`: `tok_add=2588`, `tok_mul=287`, FNV `0xd55b8e36bcd4c105`).
  - **Spine 2 (`N_2`):** `omega-llm-15.8m-om2.ck` (`OLLMCK03`, `16` looped layer applications `LP=2, LC=4, NP=3`, `.om` pretraining, `omega4096.bin`: `tok_add=290`, `tok_mul=365`, FNV `0x1594c2c38e295f6d`).
  - **Subspace Orthogonality:** `cos(u_1, u_2) = 0.106` (`106` milli), `cos(v_1, v_2) = 0.072` (`72` milli) across completely different tokenizers and representation bases.

| Substrate / Variant | Unseen `D_test` Pass (/16) | Unseen Acc (%) | Gate Test (/16) | Gate Ctrl (/8) | Ctrl Top-1 Preserved (/8) | Notes |
|---|---:|---:|---:|---:|---:|---|
| Spine 1 Baseline (`OLLMCK02`) | 8 | 50.00% | - | - | 8 | Fails all additive prompts (`0/8` pos) |
| **Spine 1 + Reconstructed `M_1` (`N_1`)** | **14** | **87.50%** | 16 | 2 | 6 | **`+37.5%` zero-gradient gain** |
| Spine 2 Baseline (`OLLMCK03`, `LV=16`) | 9 | 56.25% | - | - | 8 | Distinct looped `.om` substrate |
| **Negative Control: Naive Direct Weight Copy (`M_1 -> Spine 2`)** | **9** | **56.25%** | - | - | - | **0% gain; raw weights do not transfer across rotated substrates** |
| **Spine 2 + Native Reconstructed `M_2` (`N_2`)** | **15** | **93.75%** | **16** | **0** | **8** | **`+37.5%` zero-gradient gain; `8/8` (`100%`) zero-drift control preservation** |

- **Cross-Substrate Behavioral Equivalence on Unseen `D_test`:**
  - `agree_n1_n2 = 13 / 16` (`81.25%`), **`both_correct = 13 / 16`** (`100%` of all agreed unseen outputs match ground truth; exact equivalence `N_1(x) = N_2(x) = Truth(x)` across the 13-prompt unseen verification subdomain while `N_1 != N_2`), vs naive weight-copy negative control (`naive_agree_n1 = 11 / 16`, `naive_acc = 9 / 16`).

## Live Spark Cortex (`:18080`) Persistent Semantic ID Registration
- **`CORTEX_IMMORTAL_REGISTERED ok=1`** in space `omega-conductor-score`:
  - Persistent Semantic ID: `semid-immortal-cap-reduce-add` (`entityType: immortal_semantic_id`, `necessity_class: Reconstructible,Essential`)
  - Physical Realization 1: `impl-spine1-ck02-reduce-add` (`realized_by_substrate` via `cl-immortal-realized-s1`)
  - Physical Realization 2: `impl-spine2-ck03-reduce-add` (`realized_by_substrate` via `cl-immortal-realized-s2`)
  - Part (a) Bit-Equivalence Record: `semid-immortal-partA-identity-equiv`
  - Taxonomy Claim: `cl-immortal-class-rec` (`semid-immortal-cap-reduce-add classified_as tax-reconstructible`)
