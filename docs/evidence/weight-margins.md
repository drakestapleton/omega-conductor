# Shared weight-margin proofs

The proof of a solved edit now uses the actual rank-one projection identity and
the target-minus-rival equation from paper 588. The row 1178 specialization
uses 384 coordinates and 1536 features. Its premise is an exact solved shift.
The theorem gives no evidence that a particular floating-point row satisfies
that premise or generalizes to another task.

## Reproduce on Linux

Use Lean 4.36.0 and an existing Git clone or bare repository containing
`omega-principia` commit `049c1a96eb7188500604d7dac7347e8e7f05ce4b`.
The test reads the committed sources directly and checks their SHA-256 hashes.
It builds the modules in an empty temporary directory. No weights are required.

```sh
PRINCIPIA_REPO=$HOME/workspace/omega-principia bash tests/test_weight_margins.sh
```

The local [Interference module](../../proofs/bridges/Interference.lean) preserves
the Apache-2.0 WITH LLVM-exception Helix Cortex M1 proof source with SHA-256
`98c93921729b5cb96faf458e3926e39337be0e5090ca5ba5f05fb35ec7670791`.
It was available in the M1 research checkout. The hash identifies this copy
independently of any Helix release. The import uses that exact source.

| Result | Imported facts and scope |
| --- | --- |
| `row1178_gap` via `solved_row` | `Astra.gap` and `rank1_margin_shift` identify the integer margin at a solved activation. |
| `positive_after_cotrig` | `dotZ_ge_neg_cotrig` and `cotrig_margin_safe` require a complete nonnegative activation list and a strictly larger initial margin than the sum of harmful contributions. |
| `restore_slice` | `Astra.restore` and `cpatch_rollback_involution` give an inverse on a checked contiguous patch with a matching old slice. |
| `signed17` | Paper 300 supplies the checked pairwise-coprime bank, the product bound and signed CRT uniqueness. The M1 primes agree in order. Each absolute value must be below 2^121. |
| `retains_both` | The external observation pairs each frozen-or-parent success with the new result. Zero losses preserve both sets site by site. |

## Verification

Lean reads the constants in the kernel term of each theorem. The
[12 direct references](weight-margin-links.txt) must match the checked list.
The test rejects a fabricated dependency between two imported results.
Three further controls refute a single-residue alias, an exact tie and a
success swapped for another success.

```text
lean_version: 4.36.0
declarations_checked: 10
sorry_count: 0
native_decide_count: 0
axioms: [propext, Classical.choice, Quot.sound]
broken_model_controls: 3/3 refuted (REFUTED_AS_EXPECTED)
refuted: true
```

These are exact algebra and list claims. Projection over arbitrary functions,
list recursion and general signed CRT are outside the linear Evidentia fragment.
Their status is LEAN_VERIFIED. No hardware or behavioral qualification follows.
