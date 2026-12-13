/-!
# IdentityElimination.lean — Structural Zero-Delta Identity Theorem (Step A)

Model-to-system link:
- Zero-bias residual transformer suffix architecture modeled directly from
  `omega-helix/native/model.om` (lines 536-563, 1238-1281, commit `95663fb0`):
    `h_mid = h_in + attn(h_in) @ W_O`
    `h_out = h_mid + ffn(h_mid) @ W_D`
    `logits = final_proj(h_out, γ)`
  where `attn(x) = causalMHA(RMSNorm(x; g1); Wq, Wk, Wv)` and
  `ffn(x') = ReLU(RMSNorm(x'; g2) @ W1)` are completely unconstrained
  (possibly nonzero, trained) functions.
- Target physical witness: `merged_rh_ns_orth.sp` (`OLLMSP01`, `base_L=8, spec_L=9`,
  `D=384, H=12, F=1536`, SHA-256 `7c2834bb5e83d47bc20ca416b6120fc70e329094cceaad8bd54dbfd4bd6d5341`),
  where `W_O` (`3542064..4721712`), `W_D` (`W2`, `9443376..14161968`) are 100% `+0.0` bytes
  and `gf` (`14161968..14165040`) is bit-identical to `ck.bin` `gf`.
- Bridge to IEEE-754 binary64 (round-to-nearest-even): Section 3 formalizes exact
  IEEE-754 signed-zero and non-finite arithmetic (`+0.0`, `-0.0`, finite nonzero, `±Inf`, `NaN`),
  proving that a `+0.0`-initialized accumulator over any finite activation vector produces
  exact `+0.0`, and bit-exact residual identity `x + (+0.0) = x` holds for every finite
  non-negative-zero `x` while explicitly refuting bit-identity at `x = -0.0` and `u = ±Inf`.

-- Audit compliance (2026-11-28 + Omega Halo M7 guardrail #21):
-- - `sorry_count = 0`
-- - `native_decide_count = 0`
-- - Standard Lean 4 core axioms only (verified via `#print axioms` on every exported theorem)
-- - Explicitly models `W_O = 0 ∧ W_D = 0 ∧ γ_spec = γ_parent ∧ no_bias ∧ no_side_path ∧ finite_activations ∧ non_neg_zero_input`
-- - Broken-model negative controls included for `W_O ≠ 0`, `W_D ≠ 0`, `γ_spec ≠ γ_parent`,
--   `bias ≠ 0`, `side_path ≠ 0`, IEEE-754 `-0.0`, IEEE-754 `+Inf`, IEEE-754 `-Inf`, and IEEE-754 `NaN`.
-/

namespace OmegaConductor.IdentityElimination

-- ============================================================================
-- 1. Abstract Exact-Zero Scalar & Linear Algebra Layer
-- ============================================================================

/-- Any scalar domain with exact additive zero identity and right multiplicative annihilation.
    Covers `Int`, `Rat`, `Real`, exact Q32.32 fixed-point, and every commutative ring/field. -/
class ZeroAddScalar (α : Type) where
  zero     : α
  add      : α → α → α
  mul      : α → α → α
  add_zero : ∀ a : α, add a zero = a
  zero_add : ∀ a : α, add zero a = a
  mul_zero : ∀ a : α, mul a zero = zero

instance : ZeroAddScalar Int where
  zero     := 0
  add      := (· + ·)
  mul      := (· * ·)
  add_zero := Int.add_zero
  zero_add := Int.zero_add
  mul_zero := Int.mul_zero

abbrev Vec (α : Type) (n : Nat) := Fin n → α
abbrev Mat (α : Type) (m n : Nat) := Fin m → Fin n → α

def zeroVec {α : Type} [ZeroAddScalar α] (n : Nat) : Vec α n :=
  fun _ => ZeroAddScalar.zero

def zeroMat {α : Type} [ZeroAddScalar α] (m n : Nat) : Mat α m n :=
  fun _ _ => ZeroAddScalar.zero

def vecAdd {α : Type} [ZeroAddScalar α] {n : Nat} (u v : Vec α n) : Vec α n :=
  fun i => ZeroAddScalar.add (u i) (v i)

def finSum {α : Type} [ZeroAddScalar α] : (n : Nat) → (Fin n → α) → α
  | 0, _     => ZeroAddScalar.zero
  | n + 1, f => ZeroAddScalar.add (finSum n (fun i => f i.castSucc)) (f (Fin.last n))

theorem finSum_all_zero {α : Type} [ZeroAddScalar α] (n : Nat) (f : Fin n → α)
    (hf : ∀ i, f i = ZeroAddScalar.zero) :
    finSum n f = ZeroAddScalar.zero := by
  induction n with
  | zero => rfl
  | succ k ih =>
    simp only [finSum]
    rw [ih (fun i => f i.castSucc) (fun i => hf i.castSucc), hf (Fin.last k)]
    exact ZeroAddScalar.add_zero ZeroAddScalar.zero

/-- Row-vector times matrix multiplication: `(u @ W)_j = ∑_i u_i * W_{i,j}`. -/
def vecMatMul {α : Type} [ZeroAddScalar α] {m n : Nat}
    (u : Vec α m) (W : Mat α m n) : Vec α n :=
  fun j => finSum m (fun i => ZeroAddScalar.mul (u i) (W i j))

theorem vecMatMul_zeroMat {α : Type} [ZeroAddScalar α] {m n : Nat} (u : Vec α m) :
    vecMatMul u (zeroMat m n) = zeroVec n := by
  funext j
  unfold vecMatMul zeroMat zeroVec
  apply finSum_all_zero
  intro i
  exact ZeroAddScalar.mul_zero (u i)

theorem vecAdd_zeroVec {α : Type} [ZeroAddScalar α] {n : Nat} (x : Vec α n) :
    vecAdd x (zeroVec n) = x := by
  funext i
  exact ZeroAddScalar.add_zero (x i)

-- ============================================================================
-- 2. Zero-Bias Residual Transformer Suffix (`OLLMSP01`) & Identity Theorem
-- ============================================================================

/-- One added zero-bias residual transformer layer (`OLLMSP01` suffix layer).
    `attn` and `ffn` model arbitrary (possibly nonzero trained) pre-projection maps
    `causalMHA(RMSNorm(x; g1); Wq, Wk, Wv)` and `ReLU(RMSNorm(x'; g2) @ W1)`. -/
structure SuffixLayer (α : Type) (D F : Nat) where
  attn : Vec α D → Vec α D
  W_O  : Mat α D D
  ffn  : Vec α D → Vec α F
  W_D  : Mat α F D

def evalLayer {α : Type} [ZeroAddScalar α] {D F : Nat}
    (layer : SuffixLayer α D F) (x : Vec α D) : Vec α D :=
  let x' := vecAdd x (vecMatMul (layer.attn x) layer.W_O)
  vecAdd x' (vecMatMul (layer.ffn x') layer.W_D)

def evalLayers {α : Type} [ZeroAddScalar α] {D F : Nat} :
    List (SuffixLayer α D F) → Vec α D → Vec α D
  | [], x            => x
  | layer :: rest, x => evalLayers rest (evalLayer layer x)

def evalParent {α : Type} {D V : Nat}
    (finalProj : Vec α D → Vec α D → Vec α V) (γ_parent : Vec α D) (x : Vec α D) : Vec α V :=
  finalProj x γ_parent

def evalSuffix {α : Type} [ZeroAddScalar α] {D F V : Nat}
    (finalProj : Vec α D → Vec α D → Vec α V)
    (layers : List (SuffixLayer α D F)) (γ_spec : Vec α D) (x : Vec α D) : Vec α V :=
  finalProj (evalLayers layers x) γ_spec

theorem zero_delta_layer_identity {α : Type} [ZeroAddScalar α] {D F : Nat}
    (layer : SuffixLayer α D F)
    (hWO : layer.W_O = zeroMat D D)
    (hWD : layer.W_D = zeroMat F D) :
    ∀ x : Vec α D, evalLayer layer x = x := by
  intro x
  unfold evalLayer
  dsimp only
  rw [hWO, vecMatMul_zeroMat, vecAdd_zeroVec, hWD, vecMatMul_zeroMat, vecAdd_zeroVec]

theorem zero_delta_layers_identity {α : Type} [ZeroAddScalar α] {D F : Nat}
    (layers : List (SuffixLayer α D F))
    (hAll : ∀ l ∈ layers, l.W_O = zeroMat D D ∧ l.W_D = zeroMat F D) :
    ∀ x : Vec α D, evalLayers layers x = x := by
  induction layers with
  | nil => intro x; rfl
  | cons hd tl ih =>
    intro x
    simp only [evalLayers]
    have hHd : hd.W_O = zeroMat D D ∧ hd.W_D = zeroMat F D :=
      hAll hd (List.mem_cons_self ..)
    have hTl : ∀ l ∈ tl, l.W_O = zeroMat D D ∧ l.W_D = zeroMat F D :=
      fun l hl => hAll l (List.mem_cons_of_mem hd hl)
    rw [zero_delta_layer_identity hd hHd.1 hHd.2 x]
    exact ih hTl x

/-- **Main Structural Zero-Delta Identity Theorem (Step A, universal over all inputs `x`):**
    If every added suffix layer has `W_O = 0` and `W_D = 0`, and `γ_spec = γ_parent`, then
    the specialist suffix is identically equal to the parent model on EVERY input vector `x`
    (regardless of context length, token vocabulary, or nonzero trained `g1, Wq, Wk, Wv, g2, W1`). -/
theorem zero_delta_identity {α : Type} [ZeroAddScalar α] {D F V : Nat}
    (finalProj : Vec α D → Vec α D → Vec α V)
    (layers : List (SuffixLayer α D F))
    (γ_parent γ_spec : Vec α D)
    (hLayers : ∀ l ∈ layers, l.W_O = zeroMat D D ∧ l.W_D = zeroMat F D)
    (hGamma : γ_spec = γ_parent) :
    ∀ x : Vec α D, evalSuffix finalProj layers γ_spec x = evalParent finalProj γ_parent x := by
  intro x
  unfold evalSuffix evalParent
  rw [zero_delta_layers_identity layers hLayers x, hGamma]

/-- Single-layer specialization matching `OLLMSP01` (`base_L = 8 -> spec_L = 9`). -/
theorem zero_delta_single_layer_identity {α : Type} [ZeroAddScalar α] {D F V : Nat}
    (finalProj : Vec α D → Vec α D → Vec α V)
    (layer : SuffixLayer α D F)
    (γ_parent γ_spec : Vec α D)
    (hWO : layer.W_O = zeroMat D D)
    (hWD : layer.W_D = zeroMat F D)
    (hGamma : γ_spec = γ_parent) :
    ∀ x : Vec α D, evalSuffix finalProj [layer] γ_spec x = evalParent finalProj γ_parent x := by
  apply zero_delta_identity finalProj [layer] γ_parent γ_spec
  · intro l hl
    simp only [List.mem_singleton] at hl
    subst hl
    exact ⟨hWO, hWD⟩
  · exact hGamma

/-- Generalized residual transformer layer with explicit bias terms (`b_O`, `b_D`) and
    an explicit residual side-path (`side : Vec α D → Vec α D`), proving that `no_bias` and
    `no_side_path` are explicit structural preconditions alongside `W_O = 0 ∧ W_D = 0 ∧ γ_spec = γ_parent`. -/
structure FullSuffixLayer (α : Type) (D F : Nat) where
  attn : Vec α D → Vec α D
  W_O  : Mat α D D
  b_O  : Vec α D
  ffn  : Vec α D → Vec α F
  W_D  : Mat α F D
  b_D  : Vec α D
  side : Vec α D → Vec α D

def NoBias {α : Type} [ZeroAddScalar α] {D F : Nat} (l : FullSuffixLayer α D F) : Prop :=
  l.b_O = zeroVec D ∧ l.b_D = zeroVec D

def NoSidePath {α : Type} [ZeroAddScalar α] {D F : Nat} (l : FullSuffixLayer α D F) : Prop :=
  ∀ x : Vec α D, l.side x = zeroVec D

def evalFullLayer {α : Type} [ZeroAddScalar α] {D F : Nat}
    (layer : FullSuffixLayer α D F) (x : Vec α D) : Vec α D :=
  let x'  := vecAdd (vecAdd x (vecMatMul (layer.attn x) layer.W_O)) layer.b_O
  let x'' := vecAdd (vecAdd x' (vecMatMul (layer.ffn x') layer.W_D)) layer.b_D
  vecAdd x'' (layer.side x)

/-- Full structural identity theorem with ALL five algebraic preconditions explicit:
    `W_O = 0 ∧ W_D = 0 ∧ γ_spec = γ_parent ∧ NoBias ∧ NoSidePath`. -/
theorem zero_delta_full_identity {α : Type} [ZeroAddScalar α] {D F V : Nat}
    (finalProj : Vec α D → Vec α D → Vec α V)
    (layer : FullSuffixLayer α D F)
    (γ_parent γ_spec : Vec α D)
    (hWO : layer.W_O = zeroMat D D)
    (hWD : layer.W_D = zeroMat F D)
    (hGamma : γ_spec = γ_parent)
    (hNoBias : NoBias layer)
    (hNoSide : NoSidePath layer) :
    ∀ x : Vec α D,
      finalProj (evalFullLayer layer x) γ_spec = evalParent finalProj γ_parent x := by
  intro x
  unfold evalFullLayer evalParent
  dsimp only
  rw [hWO, vecMatMul_zeroMat, vecAdd_zeroVec, hNoBias.1, vecAdd_zeroVec,
      hWD, vecMatMul_zeroMat, vecAdd_zeroVec, hNoBias.2, vecAdd_zeroVec,
      hNoSide x, vecAdd_zeroVec, hGamma]

-- ============================================================================
-- 3. Honest IEEE-754 Binary64 (RN) Signed-Zero & Finiteness Bridge
-- ============================================================================

/-- Exact IEEE-754 binary64 value classes distinguishing `+0.0` (`0x0000...`), `-0.0` (`0x8000...`),
    finite positive/negative nonzero bit patterns, `±Inf`, and `NaN`. -/
inductive F64Val where
  | posZero
  | negZero
  | finitePos (bits : Nat)
  | finiteNeg (bits : Nat)
  | posInf
  | negInf
  | nan
  deriving DecidableEq

def F64Val.isFinite : F64Val → Bool
  | .posZero     => true
  | .negZero     => true
  | .finitePos _ => true
  | .finiteNeg _ => true
  | .posInf      => false
  | .negInf      => false
  | .nan         => false

def F64Val.isFiniteNonNegZero : F64Val → Bool
  | .posZero     => true
  | .finitePos _ => true
  | .finiteNeg _ => true
  | _            => false

/-- IEEE-754-2008 §6.3 (roundTiesToEven) multiplication by exact `+0.0`:
    - `(+0.0 or finitePos) * (+0.0) = +0.0`
    - `(-0.0 or finiteNeg) * (+0.0) = -0.0`
    - `(±Inf or NaN) * (+0.0) = NaN` -/
def f64MulPosZero : F64Val → F64Val
  | .posZero     => .posZero
  | .finitePos _ => .posZero
  | .negZero     => .negZero
  | .finiteNeg _ => .negZero
  | .posInf      => .nan
  | .negInf      => .nan
  | .nan         => .nan

/-- IEEE-754-2008 §6.3 (roundTiesToEven) addition of `x + y` when `y ∈ {+0.0, -0.0, NaN}`
    (all cases reachable by a zero-weight dot-product accumulator).
    Crucially, in roundTiesToEven:
    - `(+0.0) + (-0.0) = +0.0`
    - `(-0.0) + (+0.0) = +0.0`  (flips the sign bit of `-0.0`!)
    - `x + (+0.0) = x` for every finite non-neg-zero `x`. -/
def f64AddZeroOrNan (x y : F64Val) : F64Val :=
  match x, y with
  | _, .nan           => .nan
  | .nan, _           => .nan
  | .posZero, .posZero => .posZero
  | .posZero, .negZero => .posZero
  | .negZero, .posZero => .posZero
  | .negZero, .negZero => .negZero
  | .finitePos b, .posZero => .finitePos b
  | .finitePos b, .negZero => .finitePos b
  | .finiteNeg b, .posZero => .finiteNeg b
  | .finiteNeg b, .negZero => .finiteNeg b
  | .posInf, .posZero => .posInf
  | .posInf, .negZero => .posInf
  | .negInf, .posZero => .negInf
  | .negInf, .negZero => .negInf
  | _, _              => .nan

/-- Left-to-right `+0.0`-initialized dot product against an all-`+0.0` weight column,
    matching `kvm` in `omega-helix/native/model.om`. -/
def f64DotPosZero : (n : Nat) → (Fin n → F64Val) → F64Val
  | 0, _     => .posZero
  | n + 1, u => f64AddZeroOrNan (f64DotPosZero n (fun i => u i.castSucc))
                                (f64MulPosZero (u (Fin.last n)))

/-- Even when activations `u_i` are finite negative (making `u_i * (+0.0) = -0.0`),
    starting the IEEE-754 RN accumulator at `+0.0` keeps the dot product exact `+0.0`,
    because `(+0.0) + (-0.0) = +0.0` under roundTiesToEven! -/
theorem f64DotPosZero_eq_posZero_of_finite (n : Nat) (u : Fin n → F64Val)
    (hFin : ∀ i, (u i).isFinite = true) :
    f64DotPosZero n u = .posZero := by
  induction n with
  | zero => rfl
  | succ k ih =>
    simp only [f64DotPosZero]
    rw [ih (fun i => u i.castSucc) (fun i => hFin i.castSucc)]
    have hLast := hFin (Fin.last k)
    cases h : u (Fin.last k) <;> simp [h, F64Val.isFinite] at hLast <;> rfl

/-- Exact IEEE-754 bit-identity guard for residual addition `x + (+0.0) = x`. -/
theorem f64Add_posZero_bit_exact (x : F64Val) (hx : x.isFiniteNonNegZero = true) :
    f64AddZeroOrNan x .posZero = x := by
  cases x <;> simp [F64Val.isFiniteNonNegZero] at hx <;> rfl

/-- End-to-end IEEE-754 binary64 single-layer bit-identity theorem:
    if `x_j` is finite and `≠ -0.0` for all `j`, and all pre-projection activations
    `attn(x)` and `ffn(x)` are finite, then the two zero-weight residual additions
    preserve every single bit of `x` identically. -/
theorem ieee754_zero_delta_bit_exact {D F : Nat}
    (x : Fin D → F64Val)
    (attnOut : Fin D → F64Val)
    (ffnOut : Fin F → F64Val)
    (hx : ∀ j, (x j).isFiniteNonNegZero = true)
    (hAttn : ∀ i, (attnOut i).isFinite = true)
    (hFfn : ∀ i, (ffnOut i).isFinite = true) :
    ∀ j : Fin D,
      f64AddZeroOrNan
        (f64AddZeroOrNan (x j) (f64DotPosZero D attnOut))
        (f64DotPosZero F ffnOut) = x j := by
  intro j
  rw [f64DotPosZero_eq_posZero_of_finite D attnOut hAttn]
  rw [f64Add_posZero_bit_exact (x j) (hx j)]
  rw [f64DotPosZero_eq_posZero_of_finite F ffnOut hFfn]
  exact f64Add_posZero_bit_exact (x j) (hx j)

/-- End-to-end IEEE-754 binary64 single-layer bit-identity theorem with ALL preconditions explicit:
    `W_O = +0.0`, `W_D = +0.0`, `γ_spec = γ_parent`, `b_O = +0.0`, `b_D = +0.0`, `side = +0.0`,
    all pre-projection activations (`attnOut`, `ffnOut`) finite/bounded (guaranteed by pre-RMSNorm
    with `eps = 1e-5` on finite weights/inputs), and residual `x` finite and non-negative-zero. -/
theorem ieee754_zero_delta_full_bit_exact {D F V : Nat}
    (finalProj : (Fin D → F64Val) → (Fin D → F64Val) → (Fin V → F64Val))
    (γ_parent γ_spec : Fin D → F64Val)
    (x : Fin D → F64Val)
    (attnOut : Fin D → F64Val)
    (ffnOut : Fin F → F64Val)
    (bO bD sideOut : Fin D → F64Val)
    (hGamma : γ_spec = γ_parent)
    (hNoBiasO : ∀ j, bO j = .posZero)
    (hNoBiasD : ∀ j, bD j = .posZero)
    (hNoSide : ∀ j, sideOut j = .posZero)
    (hx : ∀ j, (x j).isFiniteNonNegZero = true)
    (hAttn : ∀ i, (attnOut i).isFinite = true)
    (hFfn : ∀ i, (ffnOut i).isFinite = true) :
    finalProj
      (fun j =>
        f64AddZeroOrNan
          (f64AddZeroOrNan
            (f64AddZeroOrNan
              (f64AddZeroOrNan
                (f64AddZeroOrNan (x j) (f64DotPosZero D attnOut))
                (bO j))
              (f64DotPosZero F ffnOut))
            (bD j))
          (sideOut j))
      γ_spec = finalProj x γ_parent := by
  have hvec : (fun j =>
        f64AddZeroOrNan
          (f64AddZeroOrNan
            (f64AddZeroOrNan
              (f64AddZeroOrNan
                (f64AddZeroOrNan (x j) (f64DotPosZero D attnOut))
                (bO j))
              (f64DotPosZero F ffnOut))
            (bD j))
          (sideOut j)) = x := by
    funext j
    rw [f64DotPosZero_eq_posZero_of_finite D attnOut hAttn,
        f64Add_posZero_bit_exact (x j) (hx j),
        hNoBiasO j, f64Add_posZero_bit_exact (x j) (hx j),
        f64DotPosZero_eq_posZero_of_finite F ffnOut hFfn,
        f64Add_posZero_bit_exact (x j) (hx j),
        hNoBiasD j, f64Add_posZero_bit_exact (x j) (hx j),
        hNoSide j, f64Add_posZero_bit_exact (x j) (hx j)]
  rw [hvec, hGamma]

-- ============================================================================
-- 4. Broken-Model Negative Controls (Proving Hypotheses Are Non-Vacuous)
-- ============================================================================

/-- Concrete 1D linear projection `finalProj(h, γ) = h * γ` for negative control witnesses. -/
def scalarProj : Vec Int 1 → Vec Int 1 → Vec Int 1 :=
  fun h γ i => h i * γ i

def unitVec1 : Vec Int 1 := fun _ => 1
def twoVec1 : Vec Int 1 := fun _ => 2
def oneMat1 : Mat Int 1 1 := fun _ _ => 1

def brokenLayerWO : SuffixLayer Int 1 1 :=
  { attn := fun _ => unitVec1, W_O := oneMat1, ffn := fun _ => unitVec1, W_D := zeroMat 1 1 }

def brokenLayerWD : SuffixLayer Int 1 1 :=
  { attn := fun _ => unitVec1, W_O := zeroMat 1 1, ffn := fun _ => unitVec1, W_D := oneMat1 }

def zeroLayer1 : SuffixLayer Int 1 1 :=
  { attn := fun _ => unitVec1, W_O := zeroMat 1 1, ffn := fun _ => unitVec1, W_D := zeroMat 1 1 }

/-- Negative control 1: `W_O ≠ 0` (even with `W_D = 0` and `γ_spec = γ_parent`) breaks identity. -/
theorem neg_ctrl_nonzero_WO_breaks_identity :
    ¬ (∀ x : Vec Int 1,
        evalSuffix scalarProj [brokenLayerWO] unitVec1 x = evalParent scalarProj unitVec1 x) := by
  intro h
  have h0 := congrFun (h (zeroVec 1)) ⟨0, Nat.zero_lt_one⟩
  simp [evalSuffix, evalParent, evalLayers, evalLayer, brokenLayerWO, scalarProj,
        vecAdd, vecMatMul, finSum, zeroVec, zeroMat, unitVec1, oneMat1, ZeroAddScalar.add,
        ZeroAddScalar.mul, ZeroAddScalar.zero] at h0

/-- Negative control 2: `W_D ≠ 0` (even with `W_O = 0` and `γ_spec = γ_parent`) breaks identity. -/
theorem neg_ctrl_nonzero_WD_breaks_identity :
    ¬ (∀ x : Vec Int 1,
        evalSuffix scalarProj [brokenLayerWD] unitVec1 x = evalParent scalarProj unitVec1 x) := by
  intro h
  have h0 := congrFun (h (zeroVec 1)) ⟨0, Nat.zero_lt_one⟩
  simp [evalSuffix, evalParent, evalLayers, evalLayer, brokenLayerWD, scalarProj,
        vecAdd, vecMatMul, finSum, zeroVec, zeroMat, unitVec1, oneMat1, ZeroAddScalar.add,
        ZeroAddScalar.mul, ZeroAddScalar.zero] at h0

/-- Negative control 3: `γ_spec ≠ γ_parent` (even with `W_O = 0` and `W_D = 0`) breaks identity. -/
theorem neg_ctrl_different_gamma_breaks_identity :
    ¬ (∀ x : Vec Int 1,
        evalSuffix scalarProj [zeroLayer1] twoVec1 x = evalParent scalarProj unitVec1 x) := by
  intro h
  have h0 := congrFun (h unitVec1) ⟨0, Nat.zero_lt_one⟩
  simp [evalSuffix, evalParent, evalLayers, evalLayer, zeroLayer1, scalarProj,
        vecAdd, vecMatMul, finSum, zeroMat, unitVec1, twoVec1, ZeroAddScalar.add,
        ZeroAddScalar.mul, ZeroAddScalar.zero] at h0

/-- Negative control 4 (IEEE-754 signed-zero guard): `-0.0 + (+0.0) = +0.0 ≠ -0.0`,
    proving the `isFiniteNonNegZero` guard is strictly necessary for bit-exactness. -/
theorem neg_ctrl_ieee754_neg_zero_breaks_bit_identity :
    f64AddZeroOrNan .negZero .posZero ≠ .negZero := by
  decide

/-- Negative control 5 (IEEE-754 finiteness guard, `+Inf`): `(+Inf) * (+0.0) = NaN`, so a
    non-finite activation destroys zero-delta identity even on a finite nonzero residual `x`. -/
theorem neg_ctrl_ieee754_inf_activation_breaks_identity :
    f64AddZeroOrNan (.finitePos 1) (f64DotPosZero 1 (fun _ => .posInf)) ≠ .finitePos 1 := by
  decide

/-- Negative control 6 (IEEE-754 finiteness guard, `-Inf`): `(-Inf) * (+0.0) = NaN`. -/
theorem neg_ctrl_ieee754_neg_inf_activation_breaks_identity :
    f64AddZeroOrNan (.finitePos 1) (f64DotPosZero 1 (fun _ => .negInf)) ≠ .finitePos 1 := by
  decide

/-- Negative control 7 (IEEE-754 finiteness guard, `NaN`): `NaN * (+0.0) = NaN`, proving
    finiteness/non-NaN activations are strictly required alongside `W_O = W_D = 0`. -/
theorem neg_ctrl_ieee754_nan_activation_breaks_identity :
    f64AddZeroOrNan (.finitePos 1) (f64DotPosZero 1 (fun _ => .nan)) ≠ .finitePos 1 := by
  decide

def brokenLayerBias : FullSuffixLayer Int 1 1 :=
  { attn := fun _ => unitVec1, W_O := zeroMat 1 1, b_O := unitVec1,
    ffn := fun _ => unitVec1, W_D := zeroMat 1 1, b_D := zeroVec 1,
    side := fun _ => zeroVec 1 }

def brokenLayerSide : FullSuffixLayer Int 1 1 :=
  { attn := fun _ => unitVec1, W_O := zeroMat 1 1, b_O := zeroVec 1,
    ffn := fun _ => unitVec1, W_D := zeroMat 1 1, b_D := zeroVec 1,
    side := fun _ => unitVec1 }

/-- Negative control 8: nonzero bias (`b_O ≠ 0`) breaks identity even when `W_O = W_D = 0`. -/
theorem neg_ctrl_nonzero_bias_breaks_identity :
    ¬ (∀ x : Vec Int 1,
        scalarProj (evalFullLayer brokenLayerBias x) unitVec1 = evalParent scalarProj unitVec1 x) := by
  intro h
  have h0 := congrFun (h (zeroVec 1)) ⟨0, Nat.zero_lt_one⟩
  simp [evalFullLayer, evalParent, brokenLayerBias, scalarProj,
        vecAdd, vecMatMul, finSum, zeroVec, zeroMat, unitVec1,
        ZeroAddScalar.add, ZeroAddScalar.mul, ZeroAddScalar.zero] at h0

/-- Negative control 9: nonzero side-path (`side ≠ 0`) breaks identity even when `W_O = W_D = 0` and `NoBias`. -/
theorem neg_ctrl_nonzero_side_path_breaks_identity :
    ¬ (∀ x : Vec Int 1,
        scalarProj (evalFullLayer brokenLayerSide x) unitVec1 = evalParent scalarProj unitVec1 x) := by
  intro h
  have h0 := congrFun (h (zeroVec 1)) ⟨0, Nat.zero_lt_one⟩
  simp [evalFullLayer, evalParent, brokenLayerSide, scalarProj,
        vecAdd, vecMatMul, finSum, zeroVec, zeroMat, unitVec1,
        ZeroAddScalar.add, ZeroAddScalar.mul, ZeroAddScalar.zero] at h0

-- ============================================================================
-- 5. Axiom Audit (#print axioms on every exported theorem)
-- ============================================================================

#print axioms finSum_all_zero
#print axioms vecMatMul_zeroMat
#print axioms vecAdd_zeroVec
#print axioms zero_delta_layer_identity
#print axioms zero_delta_layers_identity
#print axioms zero_delta_identity
#print axioms zero_delta_single_layer_identity
#print axioms zero_delta_full_identity
#print axioms f64DotPosZero_eq_posZero_of_finite
#print axioms f64Add_posZero_bit_exact
#print axioms ieee754_zero_delta_bit_exact
#print axioms ieee754_zero_delta_full_bit_exact
#print axioms neg_ctrl_nonzero_WO_breaks_identity
#print axioms neg_ctrl_nonzero_WD_breaks_identity
#print axioms neg_ctrl_different_gamma_breaks_identity
#print axioms neg_ctrl_ieee754_neg_zero_breaks_bit_identity
#print axioms neg_ctrl_ieee754_inf_activation_breaks_identity
#print axioms neg_ctrl_ieee754_neg_inf_activation_breaks_identity
#print axioms neg_ctrl_ieee754_nan_activation_breaks_identity
#print axioms neg_ctrl_nonzero_bias_breaks_identity
#print axioms neg_ctrl_nonzero_side_path_breaks_identity

end OmegaConductor.IdentityElimination
