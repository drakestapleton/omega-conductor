# Step A + Identity Elimination Schedule Verification Receipt

- **Parent Spine:** `ck.bin` (`OLLMCK02`, `V=4096, T=256, D=384, H=12, F=1536, L=8`, `base_hash=8689643349590638861`)
- **Diagnostic Workload:** `P=8` prompts, `T=8` tokens/prompt (`64` logit rows x `4096` f64 = `2,097,152 B/branch`, `35,651,584 B` across 17 branches), `C=3` resident trunk slots.
- **Schedule A (17-pack alternating, 2-layer endpoints ord 3 & ord 16):** loads=49, payload_bytes=1218075648, wall_ms=5645
- **Schedule B (Identity-Eliminated 16-pack + parent alias for ord 14):** loads=46, payload_bytes=1175580672, wall_ms=5513
- **Bit-Exact Verification (all 17 branches x 8 prompts SHA-256):** hash_byte_diffs=0
- **Identity Check (`ord 14 merged_rh_ns_orth.sp` vs `ck.bin` parent):** hash_byte_diffs=0
- **Negative Control (`ord 0 merged_rh_ns.sp` vs `ck.bin` parent):** hash_byte_diffs=253 (MUST be > 0, confirming active specialist diverges from parent)
- **Negative Control (`ord 1 ns.sp` vs `ck.bin` parent):** hash_byte_diffs=255 (MUST be > 0)

## Combined 17-Branch Stream SHA-256
- Schedule A (49 loads): `e5558205a01e1fc81ebb2211234dfa484943becf15c8c28ae36c721c7bff84c8`
- Schedule B (46 loads): `e5558205a01e1fc81ebb2211234dfa484943becf15c8c28ae36c721c7bff84c8`

## IEEE-754 Finiteness & Zero-Absorption Precondition Audit (#21)
- Parent `ck.bin` (`15,833,472` f64 weights): nonfinite_nan_inf=0, max_abs_w=1.410609
- All 17 `.sp` packs (`53,113,728` f64 weights total): total_nonfinite_nan_inf=0, max_abs_w=1.979056
- `ord 14` (`merged_rh_ns_orth.sp`) runtime pre-RMSNorm (`eps=1e-5`) activation audit over 64 tokens: nonfinite_acts=0, negzero_h_in=0 (satisfies the IEEE-754 isFiniteNonNegZero and finite-activation preconditions)
