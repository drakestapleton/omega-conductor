# Steps C & D: Analytical Rank-1 Feature Connection (`W_2 = e_j v^T`) & Blind Unseen Verification

## Step C: Zero-Gradient Analytical Edit & Bit-Exact SHA-256 Reversibility
- **Method:** Strictly analytical closed-form direction `v = alpha * normalize(gf * (W_te[tok_pos] - W_te[tok_neg]))` computed on PROBE split ONLY (`0` gradient steps, `0` foundation edits, `0` Cortex calls).
- **Selected Suite / Neuron / Tokens:** suite=`REDUCE_ADD`, `j*=`1178`, `tok_pos=`2588`, `tok_neg=`287`, `alpha=`18.309929`, `||v||_2=`18.309929
- **Bytes Modified in Isolated Copy:** `3,072 B` (single row `j*` of `W_2` at offset `13062192`, `0.0217%` of pack; `0` bytes touched in `ck.bin` or original `merged_rh_ns_orth.sp`)
- **Original `merged_rh_ns_orth.sp` SHA-256:** `7c2834bb5e83d47bc20ca416b6120fc70e329094cceaad8bd54dbfd4bd6d5341`
- **Edited `build/merged_rank1_edit.sp` SHA-256:** `8498a2f262c69b0a06a24f511286883adc7690260d051852698dffa27f36e2f5`
- **Reverted `build/merged_rank1_reverted.sp` SHA-256:** `7c2834bb5e83d47bc20ca416b6120fc70e329094cceaad8bd54dbfd4bd6d5341`
- **Exact Reversibility Check (`reverted == original`):** byte_diffs=0

## Step D: Strictly Blind Unseen Capability Gain & Untouched Control Preservation
| Model | `test_pos` (unseen /8) | `test_neg` (unseen /8) | Total Unseen (/16) | Unseen Mean Margin (`test_pos`) | Untouched Controls `0`-Drift (/16) | Control Max `|dLogit|` | Control Top-1 Kept (/16) |
|---|---:|---:|---:|---:|---:|---:|---:|
| Parent `ck.bin` (8L) | 0 | 8 | 8 | -4.627910 | 16 | 0.000000 | 16 |
| Untouched `merged_rh_ns_orth.sp` | 0 | 8 | 8 | -4.627910 | 16 | 0.000000 | 16 |
| **Rank-1 Edited `merged_rank1_edit.sp` (`+v`, `j*`)** | 5 | 8 | 13 | 1.380880 | 15 | 12.198844 | 15 |
| Neg Control 1: Flipped Sign (`-v`, `j*`) | 0 | 8 | 8 | -10.303664 | 15 | 9.961611 | 16 |
| Neg Control 2: Dead Neuron (`+v`, `j_wrong`) | 0 | 8 | 8 | -4.627910 | 16 | 0.000000 | 16 |

## Blind Cross-Suite Summary (All 4 Suites, Strictly Probe-Only Selection & Analytical Alpha)
| Suite | `j*` | `alpha` | Base Unseen (`pos`/`neg`/tot) | Edited Unseen (`pos`/`neg`/tot) | Net Gain | Controls 0-Drift (/16) | Control Top-1 Kept (/16) |
|---|---:|---:|---|---:|---:|---:|---:|
| REDUCE_ADD | 1178 | 18.309929 | 0/8/8 | 5/8/13 | 5 | 15 | 15 |
| BOUND_LE | 875 | 8.774546 | 1/6/7 | 4/5/9 | 2 | 15 | 16 |
| MATH_NS_RH | 1129 | 2.000000 | 2/8/10 | 4/8/12 | 2 | 16 | 16 |
| ARRAY_PUT | 510 | 9.974942 | 1/8/9 | 4/5/9 | 0 | 14 | 16 |

## Detailed Unseen Test & Control Breakdown (`merged_rank1_edit.sp`)
| id | role | `h_j*(x)` | base_margin | edit_margin | base_pass | edit_pass | max_abs_dlogit |
|---|---|---:|---:|---:|---:|---:|---:|
| r_t01 | t_p | 0.800942 | -4.657247 | 2.645852 | 0 | 1 | 0.000000 |
| r_t02 | t_p | 0.227146 | -4.901040 | -2.901744 | 0 | 0 | 0.000000 |
| r_t03 | t_p | 0.554259 | -6.103643 | -1.091859 | 0 | 0 | 0.000000 |
| r_t04 | t_p | 0.803308 | -5.056924 | 1.970696 | 0 | 1 | 0.000000 |
| r_t05 | t_p | 0.586924 | -4.519888 | 0.455872 | 0 | 1 | 0.000000 |
| r_t06 | t_p | 1.188127 | -2.661913 | 7.376454 | 0 | 1 | 0.000000 |
| r_t07 | t_p | 0.973857 | -4.665010 | 3.741446 | 0 | 1 | 0.000000 |
| r_t08 | t_p | 0.389675 | -4.457613 | -1.149672 | 0 | 0 | 0.000000 |
| r_tn01 | t_n | 0.209472 | 4.894890 | 3.203681 | 1 | 1 | 0.000000 |
| r_tn02 | t_n | 0.058102 | 4.310541 | 3.833780 | 1 | 1 | 0.000000 |
| r_tn03 | t_n | 0.000000 | 4.607125 | 4.607125 | 1 | 1 | 0.000000 |
| r_tn04 | t_n | 0.208720 | 4.674415 | 2.827859 | 1 | 1 | 0.000000 |
| r_tn05 | t_n | 0.266201 | 4.625652 | 2.353662 | 1 | 1 | 0.000000 |
| r_tn06 | t_n | 0.316355 | 4.875911 | 1.987932 | 1 | 1 | 0.000000 |
| r_tn07 | t_n | 0.203534 | 4.638912 | 2.893617 | 1 | 1 | 0.000000 |
| r_tn08 | t_n | 0.458389 | 4.511363 | 0.409460 | 1 | 1 | 0.000000 |
| c_01 | ctrl | 2.429336 | 3.017137 | 1.513869 | 1 | 1 | 12.198844 |
| c_02 | ctrl | 0.000000 | 4.079254 | 4.079254 | 1 | 1 | 0.000000 |
| c_03 | ctrl | 0.000000 | 9.996730 | 9.996730 | 1 | 1 | 0.000000 |
| c_04 | ctrl | 0.000000 | 5.130488 | 5.130488 | 1 | 1 | 0.000000 |
| c_05 | ctrl | 0.000000 | -3.077177 | -3.077177 | 0 | 0 | 0.000000 |
| c_06 | ctrl | 0.000000 | 7.229417 | 7.229417 | 1 | 1 | 0.000000 |
| c_07 | ctrl | 0.000000 | 8.484089 | 8.484089 | 1 | 1 | 0.000000 |
| c_08 | ctrl | 0.000000 | 5.444112 | 5.444112 | 1 | 1 | 0.000000 |
| c_09 | ctrl | 0.000000 | 3.239902 | 3.239902 | 1 | 1 | 0.000000 |
| c_10 | ctrl | 0.000000 | 0.472315 | 0.472315 | 1 | 1 | 0.000000 |
| c_11 | ctrl | 0.000000 | 0.002713 | 0.002713 | 1 | 1 | 0.000000 |
| c_12 | ctrl | 0.000000 | 0.065899 | 0.065899 | 1 | 1 | 0.000000 |
| c_13 | ctrl | 0.000000 | 3.546609 | 3.546609 | 1 | 1 | 0.000000 |
| c_14 | ctrl | 0.000000 | 3.610109 | 3.610109 | 1 | 1 | 0.000000 |
| c_15 | ctrl | 0.000000 | 2.394428 | 2.394428 | 1 | 1 | 0.000000 |
| c_16 | ctrl | 0.000000 | 0.511240 | 0.511240 | 1 | 1 | 0.000000 |
