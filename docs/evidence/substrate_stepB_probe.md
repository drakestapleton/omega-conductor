# Step B: Zero-Baseline Dormant Feature Probe (`merged_rh_ns_orth.sp`)

## 1. Provenance & Structural Root Cause
- **Substrate File (`O_RDONLY`):** `/home/drakestapleton/work/omega_principia_1/strands/merged_rh_ns_orth.sp` (`14,165,040 B`)
- **Original SHA-256:** `7c2834bb5e83d47bc20ca416b6120fc70e329094cceaad8bd54dbfd4bd6d5341`
- **Root Cause (TIES-vs-`growpro`):** Created by `ollm spmerge ck.bin 2 ...` (TIES trimmed sign-consensus) merging `growpro`-grown `s1_rh_grh.sp` and `s2_ns_euler.sp`. Because `osp_init0` referenced `grow` (`oinit`) instead of `growpro`, the TIES threshold `odl2[k] ~ 0.02316` exceeded 100% of trained deltas in `Wo`, `W2`, and `gf - gf_parent`, trimming all three back to `(0, 0, gf_parent)` while preserving live trained Layer-8 `(g1, Wq, Wk, Wv, g2, W1)` features (`F=1536`, plain ReLU).

## 2. Internal Activation & Sparsity Statistics (Pre-`W2` Post-ReLU `rl[0..1535]` & Pre-`Wo` `o[0..383]`)
- Total prompts probed (strictly calibration `probe_pos` + `probe_neg`, 64 prompts): 64
- Mean active FFN neurons per prompt (`rl_j > 0` out of 1,536): 127.031250
- Mean FFN ReLU sparsity (`rl_j == 0.0` fraction %): 91.729736
- Ever-active FFN neurons across 64 probes: 323
- Always-zero (dead) FFN neurons across 64 probes: 1213
- Mean active attention output channels (`|o_d| > 0` out of 384): 384.000000

## 3. Probe-Only Verifiable Suite Baselines & Top Selective Dormant Neurons (ZERO Test Peek)
| Suite | Baseline `probe_pos` | Baseline `probe_neg` | Best Neuron `j*` | `pos_act/8` | `pos_mean` | `neg_act/8` | `neg_mean` | Selectivity |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| REDUCE_ADD | 0/8 | 8/8 | 1178 | 8/8 | 0.671427 | 6/8 | 0.185220 | 6.853211 |
| BOUND_LE | 2/8 | 7/8 | 875 | 6/8 | 0.334833 | 1/8 | 0.061822 | 2.977393 |
| MATH_NS_RH | 2/8 | 8/8 | 1129 | 8/8 | 1.321904 | 7/8 | 0.616745 | 3.704778 |
| ARRAY_PUT | 0/8 | 6/8 | 510 | 6/8 | 0.260346 | 4/8 | 0.052103 | 2.342607 |

## 4. Selected Target Capability & Dormant Feature (Selected Strictly on Probe Split)
- **Selected Suite:** `REDUCE_ADD`
- **Selected Dormant Neuron `j*`:** `1178` (file byte offset in `W_2`: `13062192`..`13065264`)
- **Negative Control Dead Neuron `j_wrong`:** `1` (0/8 activation on `probe_pos`)
