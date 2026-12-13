import Rank1Locality
import Measurement
import Interference
import OmegaRoleEdits
import OmegaRnsFp64OnBf16Hmma

/- SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
   Exact integer projection and checked old-word models. These lemmas assume
   the activation, projection and encoding hypotheses at the edited site.
   They do not assert that an observed floating-point run meets them. -/
namespace WeightMargins

open OmegaConductor.Rank1Locality
open OmegaRnsFp64OnBf16Hmma

private theorem all_from_check (a : Nat) (xs : List Nat)
    (h : xs.all (fun b => Nat.gcd a b == 1) = true) : allCoprimeWith a xs := by
  induction xs with
  | nil => exact True.intro
  | cons b bs ih =>
    simp only [List.all_cons, Bool.and_eq_true, beq_iff_eq] at h
    exact ⟨h.1, ih h.2⟩

private theorem pairwise_from_check (ps : List Nat)
    (h : checkPairwiseCoprime ps = true) : pairwiseCoprime ps := by
  induction ps with
  | nil => exact True.intro
  | cons p ps ih =>
    simp only [checkPairwiseCoprime, Bool.and_eq_true] at h
    exact ⟨all_from_check p ps h.1, ih h.2⟩

/-- Turn the executable paper check into the proposition needed by CRT. -/
theorem bank17_pairwise : pairwiseCoprime fp64_17p :=
  pairwise_from_check fp64_17p fp64_17p_pairwise_coprime_bool

/-- The M1 bank and the paper's checked 17-prime list agree in order.
    Strict half-range bounds distinguish a signed lift from its aliases. -/
theorem signed17 {x y : Int} (rx : x.natAbs < 2 ^ 121) (ry : y.natAbs < 2 ^ 121)
    (same : ∀ p ∈ rns17Primes, x % (p : Int) = y % (p : Int)) : x = y := by
  have order : rns17Primes = fp64_17p := by decide
  rw [order] at same
  have size := fp64_17p_exceeds_2pow122_and_fits_u128.1
  exact crt_signed_unique_list bank17_pairwise same (by omega) (by omega)

/-- Paper 588 specifies the solved shift. The conductor row supplies that
    shift via its actual activation and the difference of the two heads. -/
theorem solved_row {D F : Nat} (attn : Vec Int D → Vec Int D)
    (ffn : Vec Int D → Vec Int F) (j : Fin F) (v u w x : Vec Int D)
    (goal : Int) (solved : ffn x j * dot v (vecSub u w) = goal - (dot x u - dot x w)) :
    let ed := evalHidden attn ffn (rank1Mat j v) x
    dot ed u - dot ed w = goal := by
  have hg := Astra.gap (dot x u) (dot x w) (ffn x j * dot v (vecSub u w)) 0 goal
    (by simpa using solved)
  have hr : let ed := evalHidden attn ffn (rank1Mat j v) x
            dot ed u - dot ed w = dot x u - dot x w + ffn x j * dot v (vecSub u w) :=
    rank1_margin_shift attn ffn j v u w x
  dsimp only at hr ⊢
  rw [hr]
  omega

/-- The row identifier from the 1536-feature substrate is zero-based. -/
theorem row1178_gap (attn : Vec Int 384 → Vec Int 384)
    (ffn : Vec Int 384 → Vec Int 1536) (v u w x : Vec Int 384)
    (goal : Int) (solved : ffn x 1178 * dot v (vecSub u w) = goal - (dot x u - dot x w)) :
    let ed := evalHidden attn ffn (rank1Mat 1178 v) x
    dot ed u - dot ed w = goal :=
  solved_row attn ffn 1178 v u w x goal solved

/-- Include all co-triggered rows, including ones that reduce the gap.
    Equal lengths prevent the truncated-dot interpretation. -/
theorem positive_after_cotrig (m : Int) (xs projections : List Int)
    (_full : xs.length = projections.length)
    (nonneg : ∀ i, i < xs.length → 0 ≤ xs.getD i 0)
    (budget : m > reluCoTriggerBound xs projections) :
    0 < m + dotZ xs projections :=
  cotrig_margin_safe m _ _ budget (dotZ_ge_neg_cotrig xs projections nonneg)

/-- Round-trip one checked entry followed by the complete contiguous suffix.
    The length check prevents silently ignoring an out-of-range patch. -/
theorem restore_slice (old new current : Nat) (ps : List WPair) (ws : List Nat)
    (head : Astra.swap old new current = some new)
    (_fits : ps.length ≤ ws.length) (tail : matchesOld ps ws) :
    Astra.swap new old new = some current ∧
    applyInvSlice (⟨old,new⟩ :: ps) (applyFwdSlice (⟨old,new⟩ :: ps) (current :: ws)) =
      current :: ws := by
  refine ⟨Astra.restore old new current head, cpatch_rollback_involution _ _ ?_⟩
  simp [Astra.swap] at head
  exact ⟨head, tail⟩

/-- Each site is a frozen or parent success paired with its candidate bit.
    A globally higher hit count alone cannot supply this hypothesis. -/
theorem retains_both (sites : List ReplayMeasure.Site) (z : ReplayMeasure.losses sites = 0)
    (frozen parent cand : Bool) (h : (frozen || parent, cand) ∈ sites) :
    (frozen = true ∨ parent = true) → cand = true := by
  intro before
  exact ReplayMeasure.survives sites z _ h (by simpa using before)

theorem neg_ctrl_swap :
    let s : List ReplayMeasure.Site := [(true, false), (false, true)]
    ReplayMeasure.before s = ReplayMeasure.after s ∧ ReplayMeasure.losses s = 1 := by decide

theorem neg_ctrl_insufficient_bank :
    (0 : Int) % 241 = 241 % 241 ∧ (0 : Int) ≠ 241 := by decide

theorem neg_ctrl_equality_ties :
    ¬ (1 + dotZ [1] [-1] > 0) ∧ reluCoTriggerBound [1] [-1] = 1 := by decide

#print axioms bank17_pairwise
#print axioms signed17
#print axioms solved_row
#print axioms row1178_gap
#print axioms positive_after_cotrig
#print axioms restore_slice
#print axioms retains_both
#print axioms neg_ctrl_swap
#print axioms neg_ctrl_insufficient_bank
#print axioms neg_ctrl_equality_ties
end WeightMargins
