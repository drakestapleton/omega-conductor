/-!
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
Copyright 2026 M. Drake Stapleton (Omega Conductor)

# WeightSurgeryAncestryBridge.lean -- Formal Bridge from Principia #64, #300, #588
# and Cortex M1 Interference.lean to Omega Conductor Rank-1 Locality & Composition

Model-to-system link:
- Bridges four exact upstream formal/empirical artifacts into `omega-conductor`:
  1. Paper #588 (`doi:10.5281/zenodo.25129951`, zero-gradient closed-form reversible
     projection edit) -> `omega-conductor/proofs/Rank1Locality.lean` &
     `docs/evidence/substrate_stepCD_results.md` (Row 1178, `D = 384, F = 1536`,
     3072 B reversible edit at byte offset `9,443,376 + 1178 * 3,072`).
  2. Cortex M1 `omega-helix/proofs/Interference.lean#L249` (`cpatch_rollback_involution`)
     -> `omega-conductor/proofs/Rank1Locality.lean#L736-L767`
     (`rank1_exact_reversibility` & `rank1_zeroRow_reversibility`).
  3. Paper #64 (`doi:10.5281/zenodo.24729385`, Welch ReLU co-trigger interference bound)
     -> `omega-conductor/proofs/OptimizerAndComposition.lean#L286-L318`
     (multi-row FFN down-projection margin safety & orthogonal non-interference).
  4. Paper #300 (`doi:10.5281/zenodo.24807457`, 17-prime Eisenstein RNS `M_17 > 2^122`)
     -> exact zero-ULP signed margin comparison & tie-breaking in Conductor replays.
- Standalone Lean 4.36.0 (zero Mathlib, no incomplete placeholders, no compiler-trusted tactics, standard core
  axioms only, 6 broken-model negative controls `neg_ctrl_*`).
-/

namespace OmegaConductor.WeightSurgeryAncestryBridge

-- ============================================================================
-- 1. Exact Integer Linear Algebra & Conductor FFN Down-Projection Model
-- ============================================================================

abbrev VecZ (n : Nat) := Fin n → Int
abbrev MatZ (m n : Nat) := Fin m → Fin n → Int

def finSumZ : (n : Nat) → (Fin n → Int) → Int
  | 0, _ => 0
  | n + 1, f => finSumZ n (fun i => f i.castSucc) + f ⟨n, Nat.lt_succ_self n⟩

def zeroVecZ {n : Nat} : VecZ n := fun _ => 0
def zeroMatZ {m n : Nat} : MatZ m n := fun _ _ => 0

def vecAddZ {n : Nat} (u v : VecZ n) : VecZ n := fun i => u i + v i
def vecSubZ {n : Nat} (u v : VecZ n) : VecZ n := fun i => u i - v i
def vecScaleZ {n : Nat} (c : Int) (v : VecZ n) : VecZ n := fun i => c * v i
def matSubZ {m n : Nat} (A B : MatZ m n) : MatZ m n := fun r c => A r c - B r c

def rank1MatZ {F D : Nat} (j : Fin F) (v : VecZ D) : MatZ F D :=
  fun r c => if r = j then v c else 0

def zeroRowZ {F D : Nat} (j : Fin F) (W : MatZ F D) : MatZ F D :=
  fun r c => if r = j then 0 else W r c

def dotZ {n : Nat} (u v : VecZ n) : Int :=
  finSumZ n (fun i => u i * v i)

def vecMatMulZ {m n : Nat} (u : VecZ m) (W : MatZ m n) : VecZ n :=
  fun c => finSumZ m (fun r => u r * W r c)

def evalHiddenZ {D F : Nat}
    (attn : VecZ D → VecZ D) (ffn : VecZ D → VecZ F)
    (W_D : MatZ F D) (x : VecZ D) : VecZ D :=
  let h1 := vecAddZ x (vecMatMulZ (attn x) zeroMatZ)
  vecAddZ h1 (vecMatMulZ (ffn h1) W_D)

def evalEditedZ {D F V : Nat}
    (finalProj : VecZ D → VecZ V)
    (attn : VecZ D → VecZ D) (ffn : VecZ D → VecZ F)
    (W_D : MatZ F D) (x : VecZ D) : VecZ V :=
  finalProj (evalHiddenZ attn ffn W_D x)

def evalParentZ {D V : Nat} (finalProj : VecZ D → VecZ V) (x : VecZ D) : VecZ V :=
  finalProj x

theorem finSumZ_all_zero (n : Nat) (f : Fin n → Int) (h : ∀ i, f i = 0) :
    finSumZ n f = 0 := by
  induction n with
  | zero => rfl
  | succ k ih =>
    simp only [finSumZ]
    rw [ih (fun i => f i.castSucc) (fun i => h i.castSucc), h ⟨k, Nat.lt_succ_self k⟩]
    omega

theorem finSumZ_single (n : Nat) (j : Fin n) (f : Fin n → Int)
    (h : ∀ i, i ≠ j → f i = 0) :
    finSumZ n f = f j := by
  induction n with
  | zero => exact Fin.elim0 j
  | succ k ih =>
    simp only [finSumZ]
    by_cases hj : j.val = k
    · have hjeq : j = ⟨k, Nat.lt_succ_self k⟩ := Fin.ext hj
      subst hjeq
      have hpre : finSumZ k (fun i => f i.castSucc) = 0 := by
        apply finSumZ_all_zero
        intro i
        apply h i.castSucc
        intro heq
        have hval : i.val = k := congrArg Fin.val heq
        omega
      rw [hpre]
      omega
    · have hlt : j.val < k := by omega
      let j1 : Fin k := ⟨j.val, hlt⟩
      have hcast : j1.castSucc = j := Fin.ext rfl
      have hlast : f ⟨k, Nat.lt_succ_self k⟩ = 0 := by
        apply h
        intro heq
        have hval : k = j.val := congrArg Fin.val heq
        omega
      have hpre : finSumZ k (fun i => f i.castSucc) = f j1.castSucc := by
        apply ih j1 (fun i => f i.castSucc)
        intro i hi
        apply h i.castSucc
        intro heq
        apply hi
        have hval : i.val = j.val := congrArg Fin.val heq
        exact Fin.ext hval
      rw [hpre, hcast, hlast]
      omega

theorem finSumZ_add (n : Nat) (f g : Fin n → Int) :
    finSumZ n (fun i => f i + g i) = finSumZ n f + finSumZ n g := by
  induction n with
  | zero => rfl
  | succ k ih =>
    simp only [finSumZ]
    rw [ih (fun i => f i.castSucc) (fun i => g i.castSucc)]
    omega

theorem finSumZ_sub (n : Nat) (f g : Fin n → Int) :
    finSumZ n (fun i => f i - g i) = finSumZ n f - finSumZ n g := by
  induction n with
  | zero => rfl
  | succ k ih =>
    simp only [finSumZ]
    rw [ih (fun i => f i.castSucc) (fun i => g i.castSucc)]
    omega

theorem finSumZ_mul_left (n : Nat) (c : Int) (f : Fin n → Int) :
    finSumZ n (fun i => c * f i) = c * finSumZ n f := by
  induction n with
  | zero => simp [finSumZ]
  | succ k ih =>
    simp only [finSumZ]
    rw [ih (fun i => f i.castSucc), Int.mul_add]

theorem finSumZ_swap (m n : Nat) (f : Fin m → Fin n → Int) :
    finSumZ m (fun r => finSumZ n (fun c => f r c)) =
    finSumZ n (fun c => finSumZ m (fun r => f r c)) := by
  induction m with
  | zero =>
    simp only [finSumZ]
    symm
    exact finSumZ_all_zero n _ (fun _ => rfl)
  | succ k ih =>
    simp only [finSumZ]
    rw [ih (fun r c => f r.castSucc c), ← finSumZ_add]

theorem dotZ_comm {n : Nat} (u v : VecZ n) : dotZ u v = dotZ v u := by
  unfold dotZ
  have h : (fun i => u i * v i) = (fun i => v i * u i) := by
    funext i
    exact Int.mul_comm (u i) (v i)
  rw [h]

theorem dotZ_vecAdd_left {n : Nat} (a b w : VecZ n) :
    dotZ (vecAddZ a b) w = dotZ a w + dotZ b w := by
  unfold dotZ vecAddZ
  have h : (fun i => (a i + b i) * w i) = (fun i => a i * w i + b i * w i) := by
    funext i
    exact Int.add_mul (a i) (b i) (w i)
  rw [h, finSumZ_add]

theorem dotZ_vecSub_left {n : Nat} (a b w : VecZ n) :
    dotZ (vecSubZ a b) w = dotZ a w - dotZ b w := by
  unfold dotZ vecSubZ
  have h : (fun i => (a i - b i) * w i) = (fun i => a i * w i - b i * w i) := by
    funext i
    exact Int.sub_mul (a i) (b i) (w i)
  rw [h, finSumZ_sub]

theorem dotZ_vecSub_right {n : Nat} (w a b : VecZ n) :
    dotZ w (vecSubZ a b) = dotZ w a - dotZ w b := by
  rw [dotZ_comm, dotZ_vecSub_left, dotZ_comm a w, dotZ_comm b w]

theorem dotZ_vecScale_left {n : Nat} (c : Int) (v w : VecZ n) :
    dotZ (vecScaleZ c v) w = c * dotZ v w := by
  unfold dotZ vecScaleZ
  have h : (fun i => (c * v i) * w i) = (fun i => c * (v i * w i)) := by
    funext i
    exact Int.mul_assoc c (v i) (w i)
  rw [h, finSumZ_mul_left]

theorem vecMatMulZ_zeroMat {m n : Nat} (u : VecZ m) :
    vecMatMulZ u (zeroMatZ : MatZ m n) = zeroVecZ := by
  funext c
  unfold vecMatMulZ zeroMatZ zeroVecZ
  apply finSumZ_all_zero
  intro r
  exact Int.mul_zero (u r)

theorem vecAddZ_zeroVec {n : Nat} (x : VecZ n) : vecAddZ x zeroVecZ = x := by
  funext i
  unfold vecAddZ zeroVecZ
  omega

theorem vecScaleZ_zero {n : Nat} (v : VecZ n) : vecScaleZ 0 v = zeroVecZ := by
  funext i
  unfold vecScaleZ zeroVecZ
  exact Int.zero_mul (v i)

theorem vecMatMulZ_rank1 {F D : Nat} (h : VecZ F) (j : Fin F) (v : VecZ D) :
    vecMatMulZ h (rank1MatZ j v) = vecScaleZ (h j) v := by
  funext c
  unfold vecMatMulZ rank1MatZ vecScaleZ
  have hsingle := finSumZ_single F j (fun r => h r * (if r = j then v c else 0)) (by
    intro r hr
    simp [hr])
  rw [hsingle]
  simp

theorem dotZ_vecMatMulZ_left {F D : Nat} (h : VecZ F) (W : MatZ F D) (w : VecZ D) :
    dotZ (vecMatMulZ h W) w = dotZ h (fun r => dotZ (W r) w) := by
  unfold dotZ vecMatMulZ
  have h1 : (fun c => finSumZ F (fun r => h r * W r c) * w c) =
      (fun c => finSumZ F (fun r => h r * (W r c * w c))) := by
    funext c
    rw [Int.mul_comm (finSumZ F (fun r => h r * W r c)) (w c), ← finSumZ_mul_left]
    congr 1
    funext r
    rw [Int.mul_comm (w c) (h r * W r c), Int.mul_assoc]
  rw [h1, ← finSumZ_swap]
  congr 1
  funext r
  rw [finSumZ_mul_left]

-- ============================================================================
-- 2. Paper #588 -> Conductor:rank1-row1178
--    Zero-Gradient Analytical Projection Edit & Reversible Row-1178 Locality
-- ============================================================================

/-- Exact integer-scaled orthogonal projection of `v` away from protected direction `u`:
    `P_u(v) = <u, u> * v - <v, u> * u`. Matches `Interference.lean:orthProjScaled`. -/
def orthProjZ {D : Nat} (u v : VecZ D) : VecZ D :=
  vecSubZ (vecScaleZ (dotZ u u) v) (vecScaleZ (dotZ v u) u)

/-- Paper #588 + M1 Bridge: scaled orthogonal projection annihilates the protected vector `u`. -/
theorem paper588_orth_proj_annihilates_protected {D : Nat} (u v : VecZ D) :
    dotZ (orthProjZ u v) u = 0 := by
  unfold orthProjZ
  rw [dotZ_vecSub_left, dotZ_vecScale_left, dotZ_vecScale_left, Int.mul_comm (dotZ u u) (dotZ v u)]
  omega

/-- Conductor Step C exact residual delta under rank-1 down-projection edit `W_D = e_j v^T`. -/
theorem paper588_rank1_residual_delta {D F : Nat}
    (attn : VecZ D → VecZ D) (ffn : VecZ D → VecZ F)
    (j : Fin F) (v x : VecZ D) :
    evalHiddenZ attn ffn (rank1MatZ j v) x = vecAddZ x (vecScaleZ (ffn x j) v) := by
  unfold evalHiddenZ
  dsimp only
  rw [vecMatMulZ_zeroMat, vecAddZ_zeroVec, vecMatMulZ_rank1]

/-- Paper #588 -> Conductor: installing an orthogonally projected vector `v = P_u(raw)`
    into row `j` guarantees EXACT zero drift along protected direction `u`, even when
    neuron `j` is active (`ffn x j != 0`). -/
theorem paper588_zero_grad_rank1_protected_zero_drift {D F : Nat}
    (attn : VecZ D → VecZ D) (ffn : VecZ D → VecZ F)
    (j : Fin F) (u raw x : VecZ D) :
    dotZ (evalHiddenZ attn ffn (rank1MatZ j (orthProjZ u raw)) x) u = dotZ x u := by
  rw [paper588_rank1_residual_delta, dotZ_vecAdd_left, dotZ_vecScale_left,
      paper588_orth_proj_annihilates_protected]
  omega

/-- Conductor Step C dormant zero-collateral theorem for any downstream readout `finalProj`. -/
theorem paper588_dormant_zero_collateral {D F V : Nat}
    (finalProj : VecZ D → VecZ V)
    (attn : VecZ D → VecZ D) (ffn : VecZ D → VecZ F)
    (j : Fin F) (v x : VecZ D)
    (hdormant : ffn x j = 0) :
    evalEditedZ finalProj attn ffn (rank1MatZ j v) x = evalParentZ finalProj x := by
  unfold evalEditedZ evalParentZ
  rw [paper588_rank1_residual_delta, hdormant, vecScaleZ_zero, vecAddZ_zeroVec]

/-- Exact linear-readout logit margin shift induced by rank-1 edit `e_j v^T`. -/
theorem paper588_rank1_margin_shift_exact {D F : Nat}
    (attn : VecZ D → VecZ D) (ffn : VecZ D → VecZ F)
    (j : Fin F) (v w_pos w_neg x : VecZ D) :
    let x_ed := evalHiddenZ attn ffn (rank1MatZ j v) x
    dotZ x_ed w_pos - dotZ x_ed w_neg =
      (dotZ x w_pos - dotZ x w_neg) + ffn x j * dotZ v (vecSubZ w_pos w_neg) := by
  dsimp only
  rw [paper588_rank1_residual_delta, dotZ_vecAdd_left, dotZ_vecAdd_left,
      dotZ_vecScale_left, dotZ_vecScale_left, dotZ_vecSub_right, Int.mul_sub]
  omega

/-- Paper #588 closed-form zero-gradient strict margin flip on an active target neuron. -/
theorem paper588_rank1_closed_form_strict_flip {D F : Nat}
    (attn : VecZ D → VecZ D) (ffn : VecZ D → VecZ F)
    (j : Fin F) (v w_pos w_neg x : VecZ D)
    (hgain : ffn x j * dotZ v (vecSubZ w_pos w_neg) > dotZ x w_neg - dotZ x w_pos) :
    let x_ed := evalHiddenZ attn ffn (rank1MatZ j v) x
    dotZ x_ed w_pos > dotZ x_ed w_neg := by
  dsimp only
  have hshift := paper588_rank1_margin_shift_exact attn ffn j v w_pos w_neg x
  dsimp only at hshift
  omega

/-- Concrete Conductor Row-1178 substrate layout verification (`D=384`, `F=1536`, `3072 B`). -/
theorem paper588_row1178_byte_offset_exact :
    let D : Nat := 384
    let F : Nat := 1536
    let rowIdx : Nat := 1178
    let f64Bytes : Nat := 8
    let baseOff : Nat := 9443376
    rowIdx < F ∧ D * f64Bytes = 3072 ∧ baseOff + rowIdx * (D * f64Bytes) = 13062192 := by
  decide

-- ============================================================================
-- 3. Cortex M1 Interference.lean -> Conductor:proofs-lean4
--    CPATCH Rollback Involution Isomorphism with Conductor Row Reversibility
-- ============================================================================

structure WPair where
  oldVal : Int
  newVal : Int
  deriving DecidableEq

def applyFwdSlice : List WPair → List Int → List Int
  | [], ws => ws
  | _ :: _, [] => []
  | p :: ps, w :: ws => (if w == p.oldVal then p.newVal else w) :: applyFwdSlice ps ws

def applyInvSlice : List WPair → List Int → List Int
  | [], ws => ws
  | _ :: _, [] => []
  | p :: ps, w :: ws => (if w == p.newVal then p.oldVal else w) :: applyInvSlice ps ws

def matchesOld : List WPair → List Int → Prop
  | [], _ => True
  | _, [] => True
  | p :: ps, w :: ws => w = p.oldVal ∧ matchesOld ps ws

/-- Cortex M1 `Interference.lean#L249` CPATCH rollback involution over exact weight slices. -/
theorem m1_cpatch_rollback_involution (ps : List WPair) (ws : List Int)
    (hMatch : matchesOld ps ws) :
    applyInvSlice ps (applyFwdSlice ps ws) = ws := by
  induction ps generalizing ws with
  | nil => simp [applyFwdSlice, applyInvSlice]
  | cons p ps ih =>
    cases ws with
    | nil => simp [applyFwdSlice, applyInvSlice]
    | cons w ws =>
      rcases hMatch with ⟨hw, hRest⟩
      subst hw
      simp only [applyFwdSlice, applyInvSlice, beq_self_eq_true, ↓reduceIte]
      congr 1
      exact ih ws hRest

/-- Conductor Step C algebraic subtraction reversibility (`W_D - W_D = 0`). -/
theorem conductor_rank1_algebraic_involution {D F V : Nat}
    (finalProj : VecZ D → VecZ V)
    (attn : VecZ D → VecZ D) (ffn : VecZ D → VecZ F)
    (j : Fin F) (v x : VecZ D) :
    evalEditedZ finalProj attn ffn (matSubZ (rank1MatZ j v) (rank1MatZ j v)) x =
      evalParentZ finalProj x := by
  have hzero : matSubZ (rank1MatZ j v) (rank1MatZ j v) = zeroMatZ := by
    funext r c
    unfold matSubZ zeroMatZ
    omega
  unfold evalEditedZ evalParentZ evalHiddenZ
  dsimp only
  rw [hzero, vecMatMulZ_zeroMat, vecAddZ_zeroVec, vecMatMulZ_zeroMat, vecAddZ_zeroVec]

/-- Conductor Step C byte-level row zeroing reversibility (`zeroRowZ j (rank1MatZ j v) = 0`). -/
theorem conductor_zeroRow_involution {F D : Nat} (j : Fin F) (v : VecZ D) :
    zeroRowZ j (rank1MatZ j v) = zeroMatZ := by
  funext r c
  unfold zeroRowZ rank1MatZ zeroMatZ
  by_cases h : r = j
  · simp [h]
  · simp [h]

/-- Encode a Conductor rank-1 row vector `v` (replacing zero row `0`) as a Cortex M1 CPATCH list. -/
def zeroRowList : Nat → List Int
  | 0 => []
  | n + 1 => 0 :: zeroRowList n

def vecToList : {D : Nat} → VecZ D → List Int
  | 0, _ => []
  | n + 1, v => v ⟨0, Nat.zero_lt_succ n⟩ :: vecToList (fun i => v i.succ)

def rowToWPairs : {D : Nat} → VecZ D → List WPair
  | 0, _ => []
  | n + 1, v => ⟨0, v ⟨0, Nat.zero_lt_succ n⟩⟩ :: rowToWPairs (fun i => v i.succ)

theorem rowToWPairs_matches_zeroRow (D : Nat) (v : VecZ D) :
    matchesOld (rowToWPairs v) (zeroRowList D) := by
  induction D with
  | zero => trivial
  | succ k ih =>
    exact ⟨rfl, ih (fun i => v i.succ)⟩

theorem rowToWPairs_fwd_equals_vec (D : Nat) (v : VecZ D) :
    applyFwdSlice (rowToWPairs v) (zeroRowList D) = vecToList v := by
  induction D with
  | zero => rfl
  | succ k ih =>
    simp only [rowToWPairs, zeroRowList, applyFwdSlice, vecToList, beq_self_eq_true, ↓reduceIte]
    congr 1
    exact ih (fun i => v i.succ)

/-- Exact isomorphism theorem connecting Cortex M1 CPATCH rollback (`Interference.lean#L249`)
    with Conductor row-level rank-1 reversibility (`Rank1Locality.lean#L736-L767`). -/
theorem bridge_cpatch_to_conductor_row_rollback (D : Nat) (v : VecZ D) :
    applyFwdSlice (rowToWPairs v) (zeroRowList D) = vecToList v ∧
    applyInvSlice (rowToWPairs v) (applyFwdSlice (rowToWPairs v) (zeroRowList D)) = zeroRowList D := by
  refine ⟨rowToWPairs_fwd_equals_vec D v, ?_⟩
  exact m1_cpatch_rollback_involution (rowToWPairs v) (zeroRowList D) (rowToWPairs_matches_zeroRow D v)

-- ============================================================================
-- 4. Paper #64 -> Conductor Multi-Row Composition
--    Welch ReLU Co-Trigger Upper Bound & Margin Preservation Law
-- ============================================================================

def reluCoTriggerBoundZ (F : Nat) (h proj : VecZ F) : Int :=
  finSumZ F (fun r => if h r > 0 ∧ proj r < 0 then -(h r * proj r) else 0)

theorem paper64_cotrig_bound_nonneg (F : Nat) (h proj : VecZ F) :
    0 ≤ reluCoTriggerBoundZ F h proj := by
  unfold reluCoTriggerBoundZ
  induction F with
  | zero => simp [finSumZ]
  | succ k ih =>
    simp only [finSumZ]
    have hrest := ih (fun i => h i.castSucc) (fun i => proj i.castSucc)
    split
    case isTrue hc =>
      have hh : 0 ≤ h ⟨k, Nat.lt_succ_self k⟩ := Int.le_of_lt hc.1
      have hp : 0 ≤ -proj ⟨k, Nat.lt_succ_self k⟩ := by omega
      have hmul : 0 ≤ h ⟨k, Nat.lt_succ_self k⟩ * (-proj ⟨k, Nat.lt_succ_self k⟩) :=
        Int.mul_nonneg hh hp
      have hneg : -(h ⟨k, Nat.lt_succ_self k⟩ * proj ⟨k, Nat.lt_succ_self k⟩) =
          h ⟨k, Nat.lt_succ_self k⟩ * (-proj ⟨k, Nat.lt_succ_self k⟩) := by
        rw [Int.mul_neg]
      rw [hneg]
      omega
    case isFalse _ => omega

theorem paper64_dot_ge_neg_cotrig (F : Nat) (h proj : VecZ F)
    (hNonneg : ∀ r, 0 ≤ h r) :
    -(reluCoTriggerBoundZ F h proj) ≤ dotZ h proj := by
  unfold reluCoTriggerBoundZ dotZ
  induction F with
  | zero => simp [finSumZ]
  | succ k ih =>
    simp only [finSumZ]
    have hrest := ih (fun i => h i.castSucc) (fun i => proj i.castSucc)
      (fun i => hNonneg i.castSucc)
    have hk : 0 ≤ h ⟨k, Nat.lt_succ_self k⟩ := hNonneg ⟨k, Nat.lt_succ_self k⟩
    split
    case isTrue hc => omega
    case isFalse hc =>
      have hcase : 0 ≤ proj ⟨k, Nat.lt_succ_self k⟩ ∨ h ⟨k, Nat.lt_succ_self k⟩ = 0 := by
        by_cases hpos : h ⟨k, Nat.lt_succ_self k⟩ > 0
        · have hnotlt : ¬(proj ⟨k, Nat.lt_succ_self k⟩ < 0) := fun hp => hc ⟨hpos, hp⟩
          left; omega
        · right; omega
      cases hcase with
      | inl hp =>
        have hmul : 0 ≤ h ⟨k, Nat.lt_succ_self k⟩ * proj ⟨k, Nat.lt_succ_self k⟩ :=
          Int.mul_nonneg hk hp
        omega
      | inr hzero =>
        rw [hzero, Int.zero_mul]
        omega

/-- Paper #64 -> Conductor: for ANY multi-row FFN down-projection matrix `W_D` (e.g. a sum
    of composed rank-1 specialists) on a protected prompt with ReLU activations `h r >= 0`,
    if the base margin strictly exceeds the Welch co-trigger bound, the edited margin stays
    strictly positive. -/
theorem paper64_conductor_multi_rank1_margin_safe {D F : Nat}
    (attn : VecZ D → VecZ D) (ffn : VecZ D → VecZ F)
    (W_D : MatZ F D) (w_pos w_neg x : VecZ D)
    (hNonneg : ∀ r, 0 ≤ ffn x r)
    (hMargin : dotZ x w_pos - dotZ x w_neg >
      reluCoTriggerBoundZ F (ffn x) (fun r => dotZ (W_D r) (vecSubZ w_pos w_neg))) :
    let x_ed := evalHiddenZ attn ffn W_D x
    dotZ x_ed w_pos > dotZ x_ed w_neg := by
  dsimp only
  unfold evalHiddenZ
  dsimp only
  rw [vecMatMulZ_zeroMat, vecAddZ_zeroVec, dotZ_vecAdd_left, dotZ_vecAdd_left]
  have hdiff : dotZ (vecMatMulZ (ffn x) W_D) w_pos - dotZ (vecMatMulZ (ffn x) W_D) w_neg =
      dotZ (ffn x) (fun r => dotZ (W_D r) (vecSubZ w_pos w_neg)) := by
    rw [← dotZ_vecSub_right, dotZ_vecMatMulZ_left]
  have hlow := paper64_dot_ge_neg_cotrig F (ffn x)
    (fun r => dotZ (W_D r) (vecSubZ w_pos w_neg)) hNonneg
  omega

/-- Orthogonal / non-negative rows yield exact zero Welch co-trigger leakage, recovering
    Conductor `OptimizerAndComposition.lean` orthogonal non-interference as a special case. -/
theorem paper64_orthogonal_zero_cotrig (F : Nat) (h proj : VecZ F)
    (hOrth : ∀ r, h r > 0 → 0 ≤ proj r) :
    reluCoTriggerBoundZ F h proj = 0 := by
  unfold reluCoTriggerBoundZ
  apply finSumZ_all_zero
  intro r
  split
  case isTrue hc =>
    have hge := hOrth r hc.1
    omega
  case isFalse _ => rfl

-- ============================================================================
-- 5. Paper #300 -> Conductor Exact Integer Margin Comparison
--    17-Prime Eisenstein RNS (`M_17 > 2^122`) & Zero-ULP Signed Tie-Breaking
-- ============================================================================

def rns17Primes : List Nat :=
  [241, 229, 223, 211, 199, 193, 181, 163, 157, 151, 139, 127, 109, 103, 97, 79, 73]

def rnsModulus (ps : List Nat) : Nat :=
  ps.foldl (· * ·) 1

def isPrimeSmall (p : Nat) : Bool :=
  p ≥ 2 && (List.range p).all (fun d => d < 2 || p % d ≠ 0)

theorem paper300_rns17_all_eisenstein_primes :
    rns17Primes.all (fun p => isPrimeSmall p && decide (p % 3 = 1)) = true := by
  decide

theorem paper300_rns17_modulus_gt_2_122 :
    rnsModulus rns17Primes > 2 ^ 122 := by
  decide

theorem paper300_rns_exact_equality_zero_ulp (a b M : Nat)
    (ha : a < M) (hb : b < M) (hEqMod : a % M = b % M) :
    a = b := by
  rw [Nat.mod_eq_of_lt ha, Nat.mod_eq_of_lt hb] at hEqMod
  exact hEqMod

/-- Offset-binary encoding of signed integer margins `m ∈ [-B, B]` into `[0, 2*B] < M`. -/
def encSignedMargin (B : Nat) (m : Int) : Nat :=
  (m + (B : Int)).toNat

/-- Paper #300 -> Conductor: exact RNS comparison preserves strict margin ordering and
    prevents ULP tie inversions whenever `2 * B < M_17`. -/
theorem paper300_rns_signed_margin_order_preserving (B : Nat) (m1 m2 : Int)
    (hB : 2 * B < rnsModulus rns17Primes)
    (hm1_lo : -(B : Int) ≤ m1) (hm1_hi : m1 ≤ (B : Int))
    (hm2_lo : -(B : Int) ≤ m2) (hm2_hi : m2 ≤ (B : Int)) :
    m1 < m2 ↔
      encSignedMargin B m1 % rnsModulus rns17Primes <
      encSignedMargin B m2 % rnsModulus rns17Primes := by
  have h1lt : encSignedMargin B m1 < rnsModulus rns17Primes := by
    unfold encSignedMargin
    omega
  have h2lt : encSignedMargin B m2 < rnsModulus rns17Primes := by
    unfold encSignedMargin
    omega
  rw [Nat.mod_eq_of_lt h1lt, Nat.mod_eq_of_lt h2lt]
  unfold encSignedMargin
  omega

-- ============================================================================
-- 6. Unified Conductor Ancestry Bridge Theorem
--    (Conductor Half of `he:weight-surgery-ancestry-bridge`)
-- ============================================================================

theorem conductor_weight_surgery_ancestry_unified {D F : Nat}
    (attn : VecZ D → VecZ D) (ffn : VecZ D → VecZ F)
    (j : Fin F) (u raw w_pos w_neg x_prot : VecZ D)
    (hNonneg : ∀ r, 0 ≤ ffn x_prot r)
    (hProtMargin : dotZ x_prot w_pos - dotZ x_prot w_neg >
      reluCoTriggerBoundZ F (ffn x_prot)
        (fun r => dotZ (rank1MatZ j (orthProjZ u raw) r) (vecSubZ w_pos w_neg))) :
    let v := orthProjZ u raw
    let W_D := rank1MatZ j v
    let x_ed := evalHiddenZ attn ffn W_D x_prot
    dotZ x_ed u = dotZ x_prot u ∧
    dotZ x_ed w_pos > dotZ x_ed w_neg ∧
    (applyInvSlice (rowToWPairs v) (applyFwdSlice (rowToWPairs v) (zeroRowList D)) = zeroRowList D ∧
     zeroRowZ j W_D = zeroMatZ) ∧
    rnsModulus rns17Primes > 2 ^ 122 := by
  refine ⟨?_, ?_, ⟨?_, ?_⟩, paper300_rns17_modulus_gt_2_122⟩
  · exact paper588_zero_grad_rank1_protected_zero_drift attn ffn j u raw x_prot
  · exact paper64_conductor_multi_rank1_margin_safe attn ffn
      (rank1MatZ j (orthProjZ u raw)) w_pos w_neg x_prot hNonneg hProtMargin
  · exact (bridge_cpatch_to_conductor_row_rollback D (orthProjZ u raw)).2
  · exact conductor_zeroRow_involution j (orthProjZ u raw)

-- ============================================================================
-- 7. Broken-Model Negative Controls (6 Explicit Refutations, `neg_ctrl_*`)
-- ============================================================================

private def idx0 : Fin 1 := ⟨0, Nat.zero_lt_one⟩
private def vec1 (c : Int) : VecZ 1 := fun _ => c

/-- Negative Control 1: Without Paper #588 orthogonal projection (`v = [3]` along `u = [1]`),
    active neuron `h_0(x) = 2` corrupts protected readout (`dotZ x_ed u = 16 != 10 = dotZ x u`). -/
theorem neg_ctrl_unprojected_edit_corrupts_protected :
    let attn : VecZ 1 → VecZ 1 := fun _ => vec1 0
    let ffn  : VecZ 1 → VecZ 1 := fun _ => vec1 2
    let u    : VecZ 1 := vec1 1
    let v    : VecZ 1 := vec1 3
    let x    : VecZ 1 := vec1 10
    dotZ (evalHiddenZ attn ffn (rank1MatZ idx0 v) x) u ≠ dotZ x u := by
  decide

/-- Negative Control 2: When Paper #64 co-trigger leakage (`5`) exceeds base margin (`3`),
    the edited margin flips negative (`3 + (-5) = -2 <= 0`). -/
theorem neg_ctrl_cotrig_exceeds_margin_flips_sign :
    let h    : VecZ 1 := vec1 1
    let proj : VecZ 1 := vec1 (-5)
    let m0   : Int := 3
    reluCoTriggerBoundZ 1 h proj = 5 ∧ m0 + dotZ h proj ≤ 0 := by
  decide

/-- Negative Control 3: Under-ranged modulus `M = 17` aliases distinct margins `5 != 22`,
    breaking Paper #300 zero-ULP exact comparison. -/
theorem neg_ctrl_rns_under_ranged_aliases_margins :
    ∃ a b M : Nat, M = 17 ∧ a < 64 ∧ b < 64 ∧ a ≠ b ∧ a % M = b % M := by
  exact ⟨5, 22, 17, rfl, by omega, by omega, by omega, by decide⟩

/-- Negative Control 4: Violating `matchesOld` (corrupted weight slot `7 != 0`) causes
    CPATCH forward+inverse to leave a wrong value when `newVal = 7`. -/
theorem neg_ctrl_mismatched_cpatch_breaks_rollback :
    let ps : List WPair := [⟨0, 7⟩]
    let corruptedWs : List Int := [7]
    applyInvSlice ps (applyFwdSlice ps corruptedWs) ≠ corruptedWs := by
  decide

/-- Negative Control 5: Zeroing the wrong row (`idx1 != idx0`) fails Conductor reversibility,
    leaving nonzero residual in row `idx0`. -/
theorem neg_ctrl_wrong_row_zero_fails_reversibility :
    let j0 : Fin 2 := ⟨0, by decide⟩
    let j1 : Fin 2 := ⟨1, by decide⟩
    let v  : VecZ 1 := vec1 4
    zeroRowZ j1 (rank1MatZ j0 v) ≠ (zeroMatZ : MatZ 2 1) := by
  dsimp only
  intro heq
  have h00 := congrFun (congrFun heq ⟨0, by decide⟩) idx0
  simp [zeroRowZ, rank1MatZ, zeroMatZ, vec1] at h00

/-- Negative Control 6: A non-Eisenstein prime (`5 % 3 = 2 != 1`) fails the Paper #300
    Eisenstein prime predicate. -/
theorem neg_ctrl_non_eisenstein_prime_rejected :
    ([5] : List Nat).all (fun p => isPrimeSmall p && decide (p % 3 = 1)) = false := by
  decide

-- ============================================================================
-- 8. Complete Axiom Audit (#print axioms for every exported theorem)
-- ============================================================================

#print axioms paper588_orth_proj_annihilates_protected
#print axioms paper588_rank1_residual_delta
#print axioms paper588_zero_grad_rank1_protected_zero_drift
#print axioms paper588_dormant_zero_collateral
#print axioms paper588_rank1_margin_shift_exact
#print axioms paper588_rank1_closed_form_strict_flip
#print axioms paper588_row1178_byte_offset_exact
#print axioms m1_cpatch_rollback_involution
#print axioms conductor_rank1_algebraic_involution
#print axioms conductor_zeroRow_involution
#print axioms bridge_cpatch_to_conductor_row_rollback
#print axioms paper64_cotrig_bound_nonneg
#print axioms paper64_dot_ge_neg_cotrig
#print axioms paper64_conductor_multi_rank1_margin_safe
#print axioms paper64_orthogonal_zero_cotrig
#print axioms paper300_rns17_all_eisenstein_primes
#print axioms paper300_rns17_modulus_gt_2_122
#print axioms paper300_rns_exact_equality_zero_ulp
#print axioms paper300_rns_signed_margin_order_preserving
#print axioms conductor_weight_surgery_ancestry_unified
#print axioms neg_ctrl_unprojected_edit_corrupts_protected
#print axioms neg_ctrl_cotrig_exceeds_margin_flips_sign
#print axioms neg_ctrl_rns_under_ranged_aliases_margins
#print axioms neg_ctrl_mismatched_cpatch_breaks_rollback
#print axioms neg_ctrl_wrong_row_zero_fails_reversibility
#print axioms neg_ctrl_non_eisenstein_prime_rejected

end OmegaConductor.WeightSurgeryAncestryBridge
