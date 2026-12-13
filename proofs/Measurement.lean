import Std

/- SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
   Measurement laws for conductor_metrics.om and conductor_recurse.om.
   hit, gain and loss are per-site counters. Inputs here are already
   decoded. This model does not certify parsing, arithmetic on a GPU,
   or the truth of an external verifier. -/
namespace ReplayMeasure

abbrev Site := Bool × Bool
def hit (xs : List Site) (p : Site → Bool) := (xs.filter p).length
def before (xs : List Site) := hit xs Prod.fst
def after (xs : List Site) := hit xs Prod.snd
def gains (xs : List Site) := hit xs (fun s => !s.1 && s.2)
def losses (xs : List Site) := hit xs (fun s => s.1 && !s.2)
def flip (xs : List Site) := hit xs (fun s => s.1 != s.2)

theorem balance (xs : List Site) :
    before xs + gains xs = after xs + losses xs := by
  unfold before gains after losses hit
  induction xs with
  | nil => rfl
  | cons s xs ih =>
    rcases s with ⟨a,b⟩
    cases a <;> cases b <;> simp [List.filter] at * <;> omega

theorem changes (xs : List Site) :
    gains xs + losses xs = flip xs := by
  unfold gains losses flip hit
  induction xs with
  | nil => rfl
  | cons s xs ih =>
    rcases s with ⟨a,b⟩
    cases a <;> cases b <;> simp [List.filter] at * <;> omega

theorem survives (xs : List Site) (z : losses xs = 0) :
    ∀ s ∈ xs, s.1 = true → s.2 = true := by
  have miss : (true,false) ∉ xs := by simpa [losses,hit] using z
  rintro ⟨a,b⟩ mem ha
  cases a <;> cases b <;> simp_all

theorem equalTotalsCanHideDamage :
    let xs := [(true,false),(false,true)]
    before xs = after xs ∧ losses xs = 1 := by decide

theorem rivalIsWeaker :
    ∃ t r other : Nat, r < t ∧ t < other := by
  exact ⟨2,1,3,by decide⟩

theorem fixedReference (xs : List Site) (n : Nat)
    (a : before xs = n) (b : gains xs = 1) (c : losses xs = 2) :
    after xs + 1 = n := by
  have := balance xs
  omega

theorem prefixOnly : [32,109] ++ [117,108] = [32,109,117,108] ∧
    [32,109] ≠ [32,109,117,108] := by decide

def admissible (positive control : List Site) (cap expected kept : Nat) : Prop :=
  gains positive > 0 ∧ losses positive = 0 ∧ losses control = 0 ∧
    cap = 0 ∧ kept = expected

theorem strictImprovement (p c : List Site) (t n k : Nat)
    (h : admissible p c t n k) : before p < after p := by
  rcases h with ⟨a,b,_⟩
  have := balance p
  omega

theorem rejectsControl (p c : List Site) (t n k : Nat) (h : k < n) :
    ¬ admissible p c t n k := by
  intro a
  have := a.2.2.2.2
  omega

theorem roleReversal (p c : List Site) (t n k : Nat) (h : losses c > 0) :
    ¬ admissible p c t n k := by
  intro a
  have := a.2.2.1
  omega

theorem rowAddress :
    48 + 8 * (1180416 + 1178 * 384) = 13062192 ∧
    13062192 + 384 * 8 = 13065264 ∧ 13065264 ≤ 14165040 := by decide

#print axioms balance
#print axioms changes
#print axioms survives
#print axioms equalTotalsCanHideDamage
#print axioms rivalIsWeaker
#print axioms fixedReference
#print axioms prefixOnly
#print axioms strictImprovement
#print axioms rejectsControl
#print axioms roleReversal
#print axioms rowAddress
end ReplayMeasure
