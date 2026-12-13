/-!
# ScheduleBound.lean — 1-Resident-Specialist Load Lower Bound & `49 -> 46` Identity Reduction

Model-to-system link:
- Models the 1-resident-specialist, `C`-slot shared-trunk prompt-cache execution engine
  in `omega-conductor/om/core/conductor_audit.om` and `omega-conductor/om/engine/conductor_opt.om`,
  matching the G5/G10 alternating schedule (`S = 17 -> 16`, `P = 8`, `C = 3`, `49 -> 46` loads)
  and Milestone IV/VI selective routing (`k ∈ {1, 2, 3}` specialists per prompt).
- Crucially, `schedule_lower_bound` proves `loads ≥ 1 + (S - 1) * ceil(P / C)` for EVERY
  valid single-residency (no trunk recomputation) schedule—not merely wave-aligned schedules—
  via probe transitions `t_r = (r + 1) * (S - 1) - 1`, and `altSchedule_optimal` constructs
  an explicit alternating (boustrophedon) schedule achieving exact equality.

Audit compliance (2026-11-28):
- `sorry_count = 0`
- `native_decide_count = 0`
- Standard Lean 4 core axioms only (verified via `#print axioms` on every exported theorem)
- Broken-model negative controls included for `45` loads on `(16, 8, 3)`, `48` loads on `(17, 8, 3)`,
  `C = 0` cache violation, and omitted required specialist.
-/

namespace OmegaConductor.ScheduleBound

-- ============================================================================
-- 1. Elementary Arithmetic, Finite Counting & Pigeonhole (Pure Lean 4 Core)
-- ============================================================================

private theorem add_one_mul (a b : Nat) : (a + 1) * b = a * b + b := by
  rw [Nat.add_mul, Nat.one_mul]

private theorem div_eq_of_bounds {t q m : Nat} (hm : m ≥ 1)
    (hlo : q * m ≤ t) (hhi : t < (q + 1) * m) : t / m = q := by
  have h1 : (q + 1) * m = q * m + m := add_one_mul q m
  have hlt : t - q * m < m := by omega
  have ht : t = q * m + (t - q * m) := by omega
  calc t / m = (q * m + (t - q * m)) / m := by rw [← ht]
    _ = ((t - q * m) + m * q) / m := by rw [Nat.add_comm, Nat.mul_comm]
    _ = (t - q * m) / m + q := Nat.add_mul_div_left (t - q * m) q (by omega)
    _ = 0 + q := by rw [Nat.div_eq_of_lt hlt]
    _ = q := Nat.zero_add q

def sumFin : (n : Nat) → (Fin n → Nat) → Nat
  | 0, _     => 0
  | n + 1, f => sumFin n (fun i => f i.castSucc) + f (Fin.last n)

def countFin : (n : Nat) → (Fin n → Bool) → Nat
  | 0, _     => 0
  | n + 1, f => countFin n (fun i => f i.castSucc) + (if f (Fin.last n) then 1 else 0)

theorem sumFin_add (n : Nat) (f g : Fin n → Nat) :
    sumFin n (fun i => f i + g i) = sumFin n f + sumFin n g := by
  induction n with
  | zero => rfl
  | succ k ih =>
    simp only [sumFin]
    rw [ih (fun i => f i.castSucc) (fun i => g i.castSucc)]
    omega

theorem le_sumFin (n : Nat) (f : Fin n → Nat) (j : Fin n) :
    f j ≤ sumFin n f := by
  induction n with
  | zero => exact Fin.elim0 j
  | succ k ih =>
    simp only [sumFin]
    refine Fin.lastCases ?_ ?_ j
    · omega
    · intro i
      have h := ih (fun x => f x.castSucc) i
      omega

theorem sumFin_le_mul (n c : Nat) (f : Fin n → Nat) (h : ∀ i, f i ≤ c) :
    sumFin n f ≤ n * c := by
  induction n with
  | zero => simp [sumFin]
  | succ k ih =>
    simp only [sumFin]
    have hk := ih (fun i => f i.castSucc) (fun i => h i.castSucc)
    have hl := h (Fin.last k)
    have hmul : (k + 1) * c = k * c + c := add_one_mul k c
    omega

theorem countFin_le_n (n : Nat) (f : Fin n → Bool) :
    countFin n f ≤ n := by
  induction n with
  | zero => simp [countFin]
  | succ k ih =>
    simp only [countFin]
    have hk := ih (fun i => f i.castSucc)
    cases f (Fin.last k) <;> simp <;> omega

theorem countFin_eq_zero (n : Nat) (f : Fin n → Bool) (hf : ∀ i, f i = false) :
    countFin n f = 0 := by
  induction n with
  | zero => rfl
  | succ k ih =>
    simp only [countFin, hf (Fin.last k), Bool.false_eq_true, ↓reduceIte, Nat.add_zero]
    exact ih (fun i => f i.castSucc) (fun i => hf i.castSucc)

theorem countFin_true (n : Nat) : countFin n (fun _ => true) = n := by
  induction n with
  | zero => rfl
  | succ k ih =>
    simp only [countFin, ↓reduceIte]
    rw [ih]

theorem countFin_singleton (n : Nat) (q : Fin n) :
    countFin n (fun p => decide (p = q)) = 1 := by
  induction n with
  | zero => exact Fin.elim0 q
  | succ k ih =>
    simp only [countFin]
    refine Fin.lastCases ?_ ?_ q
    · have hz : countFin k (fun i : Fin k => decide (i.castSucc = Fin.last k)) = 0 := by
        apply countFin_eq_zero
        intro i
        simp only [decide_eq_false_iff_not]
        intro heq
        have hval := congrArg Fin.val heq
        simp only [Fin.val_castSucc, Fin.val_last] at hval
        omega
      simp [hz]
    · intro q'
      have hlast : decide (Fin.last k = q'.castSucc) = false := by
        simp only [decide_eq_false_iff_not]
        intro heq
        have hval := congrArg Fin.val heq
        simp only [Fin.val_castSucc, Fin.val_last] at hval
        omega
      have hcast : (fun i : Fin k => decide (i.castSucc = q'.castSucc)) =
          (fun i : Fin k => decide (i = q')) := by
        funext i
        simp [Fin.castSucc_inj]
      simp [hlast, hcast, ih q']

theorem countFin_le_one_of_unique (n : Nat) (f : Fin n → Bool)
    (huniq : ∀ i j : Fin n, f i = true → f j = true → i = j) :
    countFin n f ≤ 1 := by
  induction n with
  | zero => simp [countFin]
  | succ k ih =>
    simp only [countFin]
    cases hf : f (Fin.last k)
    · simp only [Bool.false_eq_true, ↓reduceIte, Nat.add_zero]
      apply ih (fun i => f i.castSucc)
      intro i j hi hj
      exact Fin.castSucc_inj.mp (huniq i.castSucc j.castSucc hi hj)
    · simp only [↓reduceIte]
      have hzero : countFin k (fun i => f i.castSucc) = 0 := by
        apply countFin_eq_zero
        intro i
        cases hi : f i.castSucc
        · rfl
        · exfalso
          have heq := huniq i.castSucc (Fin.last k) hi hf
          have hval := congrArg Fin.val heq
          simp only [Fin.val_castSucc, Fin.val_last] at hval
          omega
      omega

/-- Double-counting cover bound: if every `p` with `pred p = true` falls into bucket `bucket p`
    satisfying `inBucket (bucket p) p = true`, then `countFin P pred` is bounded above by the
    sum of bucket counts. -/
theorem countFin_le_sum_buckets (P M : Nat) (pred : Fin P → Bool)
    (bucket : Fin P → Fin M) (inBucket : Fin M → Fin P → Bool)
    (hcov : ∀ p : Fin P, pred p = true → inBucket (bucket p) p = true) :
    countFin P pred ≤ sumFin M (fun r => countFin P (fun p => inBucket r p)) := by
  induction P with
  | zero => simp [countFin]
  | succ k ih =>
    simp only [countFin]
    rw [sumFin_add M
      (fun r => countFin k (fun p => inBucket r p.castSucc))
      (fun r => if inBucket r (Fin.last k) then 1 else 0)]
    have hk := ih (fun p => pred p.castSucc) (fun p => bucket p.castSucc)
      (fun r p => inBucket r p.castSucc) (fun p hp => hcov p.castSucc hp)
    cases hp : pred (Fin.last k)
    · simp only [Bool.false_eq_true, ↓reduceIte, Nat.add_zero]
      omega
    · simp only [↓reduceIte]
      have hb : inBucket (bucket (Fin.last k)) (Fin.last k) = true := hcov (Fin.last k) hp
      have hterm : 1 ≤ sumFin M (fun r => if inBucket r (Fin.last k) then 1 else 0) := by
        have hle := le_sumFin M (fun r => if inBucket r (Fin.last k) then 1 else 0)
          (bucket (Fin.last k))
        simp [hb] at hle
        exact hle
      omega

/-- Predicate-restricted pigeonhole principle: an injection from `{p : Fin P | pred p = true}`
    into `Fin C` implies `countFin P pred ≤ C`. -/
theorem countFin_le_of_inj_pred {P C : Nat} (pred : Fin P → Bool) (g : Fin P → Fin C)
    (hinj : ∀ p1 p2 : Fin P, pred p1 = true → pred p2 = true → g p1 = g p2 → p1 = p2) :
    countFin P pred ≤ C := by
  have h1 := countFin_le_sum_buckets P C pred g (fun r p => pred p && decide (g p = r))
    (fun p hp => by simp [hp])
  have h2 : sumFin C (fun r => countFin P (fun p => pred p && decide (g p = r))) ≤ C * 1 := by
    apply sumFin_le_mul
    intro r
    apply countFin_le_one_of_unique
    intro i j hi hj
    simp only [Bool.and_eq_true, decide_eq_true_eq] at hi hj
    exact hinj i j hi.1 hj.1 (hi.2.trans hj.2.symm)
  omega

/-- Classic finite pigeonhole: an injection `Fin S → Fin L` forces `S ≤ L`. -/
theorem le_of_fin_inj {S L : Nat} (f : Fin S → Fin L)
    (hinj : ∀ i j : Fin S, f i = f j → i = j) : S ≤ L := by
  have h := countFin_le_of_inj_pred (fun _ : Fin S => true) f (fun i j _ _ hij => hinj i j hij)
  rw [countFin_true] at h
  exact h

-- ============================================================================
-- 2. Ceiling Division & Optimal Load Formula
-- ============================================================================

def ceilDiv (P C : Nat) : Nat :=
  (P + C - 1) / C

def minLoads (S P C : Nat) : Nat :=
  1 + (S - 1) * ceilDiv P C

theorem ceilDiv_pos (P C : Nat) (hP : P ≥ 1) (hC : C ≥ 1) :
    ceilDiv P C ≥ 1 := by
  unfold ceilDiv
  have h : C ≤ P + C - 1 := by omega
  exact Nat.div_pos h (by omega)

theorem pred_ceilDiv_mul_lt (P C : Nat) (hP : P ≥ 1) (hC : C ≥ 1) :
    (ceilDiv P C - 1) * C < P := by
  unfold ceilDiv
  have h1 : (P + C - 1) / C * C ≤ P + C - 1 := Nat.div_mul_le_self (P + C - 1) C
  have hpos : 1 ≤ (P + C - 1) / C := Nat.div_pos (by omega) (by omega)
  have hsub : ((P + C - 1) / C - 1) * C + C = (P + C - 1) / C * C := by
    have hadd : ((P + C - 1) / C - 1) + 1 = (P + C - 1) / C := by omega
    calc ((P + C - 1) / C - 1) * C + C
        = (((P + C - 1) / C - 1) + 1) * C := (add_one_mul _ C).symm
      _ = (P + C - 1) / C * C := by rw [hadd]
  omega

theorem le_ceilDiv_mul (P C : Nat) (hC : C ≥ 1) :
    P ≤ ceilDiv P C * C := by
  unfold ceilDiv
  have hmod := Nat.div_add_mod (P + C - 1) C
  have hrem : (P + C - 1) % C < C := Nat.mod_lt _ (by omega)
  have hcomm : C * ((P + C - 1) / C) = (P + C - 1) / C * C := Nat.mul_comm _ _
  omega

-- ============================================================================
-- 3. Valid 1-Resident-Specialist, C-Slot Prompt-Cache Schedules
-- ============================================================================

/-- A complete 1-resident-specialist schedule for `S` required distinct specialists and `P`
    prompts under a `C`-slot shared-trunk prompt cache (zero trunk recomputation: each prompt
    has a single contiguous residency window `[birth p, death p]` across specialist loads). -/
structure ValidSchedule (S P C : Nat) where
  loads        : Nat
  spec         : Fin loads → Fin S
  birth        : Fin P → Nat
  death        : Fin P → Nat
  window_valid : ∀ p : Fin P, birth p ≤ death p ∧ death p < loads
  complete     : ∀ (p : Fin P) (s : Fin S),
    ∃ k : Fin loads, birth p ≤ k.val ∧ k.val ≤ death p ∧ spec k = s
  slot_cap     : ∀ t : Nat,
    countFin P (fun p => decide (birth p ≤ t ∧ t < death p)) ≤ C

/-- Every prompt's residency window spans at least `S` loads (`death p - birth p + 1 ≥ S`),
    because each load holds only 1 specialist and all `S` distinct specialists must run. -/
theorem prompt_span_ge_S {S P C : Nat} (sched : ValidSchedule S P C) (p : Fin P) :
    sched.birth p + (S - 1) ≤ sched.death p := by
  by_cases hS : S = 0
  · subst hS; have hw := (sched.window_valid p).1; omega
  · let len := sched.death p - sched.birth p + 1
    let pick : Fin S → Fin sched.loads := fun s => Classical.choose (sched.complete p s)
    have hpick : ∀ s : Fin S,
        sched.birth p ≤ (pick s).val ∧ (pick s).val ≤ sched.death p ∧ sched.spec (pick s) = s :=
      fun s => Classical.choose_spec (sched.complete p s)
    let f : Fin S → Fin len := fun s =>
      ⟨(pick s).val - sched.birth p, by
        have hp := hpick s
        omega⟩
    have hinj : ∀ s1 s2 : Fin S, f s1 = f s2 → s1 = s2 := by
      intro s1 s2 hfeq
      have hval : (pick s1).val - sched.birth p = (pick s2).val - sched.birth p :=
        congrArg Fin.val hfeq
      have hp1 := hpick s1
      have hp2 := hpick s2
      have hkeq : pick s1 = pick s2 := Fin.ext (by omega)
      calc s1 = sched.spec (pick s1) := hp1.2.2.symm
        _ = sched.spec (pick s2) := by rw [hkeq]
        _ = s2 := hp2.2.2
    have hSle : S ≤ len := le_of_fin_inj f hinj
    have hw := (sched.window_valid p).1
    omega

/-- **Main Schedule Lower Bound Theorem (Step A + M-VI):**
    For EVERY `S ≥ 1, P ≥ 1, C ≥ 1`, every valid 1-resident-specialist, `C`-slot complete
    schedule requires at least `1 + (S - 1) * ceil(P / C)` specialist loads. -/
theorem schedule_lower_bound {S P C : Nat} (hS : S ≥ 1) (hP : P ≥ 1) (hC : C ≥ 1)
    (sched : ValidSchedule S P C) :
    minLoads S P C ≤ sched.loads := by
  unfold minLoads
  by_cases hS1 : S = 1
  · subst hS1
    simp only [Nat.sub_self, Nat.zero_mul, Nat.add_zero]
    have hw := (sched.window_valid ⟨0, by omega⟩).2
    omega
  · have hS2 : S ≥ 2 := by omega
    let m := S - 1
    have hm : m ≥ 1 := by omega
    let W := ceilDiv P C
    have hW : W ≥ 1 := ceilDiv_pos P C hP hC
    refine Nat.le_of_not_lt (fun hlt => ?_)
    have hmw_eq : (S - 1) * ceilDiv P C = m * W := rfl
    have hle : sched.loads ≤ m * W := by omega
    by_cases hW1 : W = 1
    · have hspan := prompt_span_ge_S sched ⟨0, by omega⟩
      have hw := (sched.window_valid ⟨0, by omega⟩).2
      have hmw : m * W = m := by rw [hW1, Nat.mul_one]
      omega
    · have hW2 : W ≥ 2 := by omega
      -- Probe transitions t_r = (r + 1) * m - 1 for r ∈ Fin (W - 1)
      let probe : Fin (W - 1) → Nat := fun r => (r.val + 1) * m - 1
      have hbirth_lt : ∀ p : Fin P, sched.birth p < (W - 1) * m := by
        intro p
        have hspan := prompt_span_ge_S sched p
        have hw := (sched.window_valid p).2
        have hmul : (W - 1) * m + m = m * W := by
          calc (W - 1) * m + m = ((W - 1) + 1) * m := (add_one_mul _ m).symm
            _ = W * m := by congr 1; omega
            _ = m * W := Nat.mul_comm W m
        omega
      let bucket : Fin P → Fin (W - 1) := fun p =>
        ⟨sched.birth p / m, by
          have hb := hbirth_lt p
          exact Nat.div_lt_of_lt_mul (by rw [Nat.mul_comm]; exact hb)⟩
      have hlive : ∀ p : Fin P,
          sched.birth p ≤ probe (bucket p) ∧ probe (bucket p) < sched.death p := by
        intro p
        have hspan := prompt_span_ge_S sched p
        have hdiv := Nat.div_add_mod (sched.birth p) m
        have hrem : sched.birth p % m < m := Nat.mod_lt _ (by omega)
        have hcomm : m * (sched.birth p / m) = (sched.birth p / m) * m := Nat.mul_comm _ _
        have hadd1 : (sched.birth p / m + 1) * m = (sched.birth p / m) * m + m :=
          add_one_mul _ m
        dsimp only [probe, bucket]
        omega
      have hcover := countFin_le_sum_buckets P (W - 1) (fun _ => true) bucket
        (fun r p => decide (sched.birth p ≤ probe r ∧ probe r < sched.death p))
        (fun p _ => by simp [hlive p])
      rw [countFin_true] at hcover
      have hsum_le : sumFin (W - 1)
          (fun r => countFin P (fun p => decide (sched.birth p ≤ probe r ∧ probe r < sched.death p)))
          ≤ (W - 1) * C :=
        sumFin_le_mul (W - 1) C _ (fun r => sched.slot_cap (probe r))
      have hlt_P : (W - 1) * C < P := pred_ceilDiv_mul_lt P C hP hC
      omega

-- ============================================================================
-- 4. Explicit Constructive Alternating Schedule Achieving Exact Equality
-- ============================================================================

def altSpecVal (S k : Nat) : Nat :=
  let m := S - 1
  if (k / m) % 2 == 0 then k % m else m - (k % m)

theorem altSpecVal_lt (S k : Nat) (hS : S ≥ 2) : altSpecVal S k < S := by
  unfold altSpecVal
  dsimp only
  split
  · have hr : k % (S - 1) < S - 1 := Nat.mod_lt k (by omega)
    omega
  · omega

def altSpec (S : Nat) (hS : S ≥ 2) (k : Nat) : Fin S :=
  ⟨altSpecVal S k, altSpecVal_lt S k hS⟩

/-- Constructive alternating (boustrophedon) schedule matching `1 + (S - 1) * ceil(P / C)`
    loads exactly by carrying the endpoint specialist across every wave boundary. -/
def altSchedule (S P C : Nat) (hS : S ≥ 1) (_hP : P ≥ 1) (hC : C ≥ 1) : ValidSchedule S P C :=
  if hS1 : S = 1 then
    { loads := 1
      spec := fun _ => ⟨0, by omega⟩
      birth := fun _ => 0
      death := fun _ => 0
      window_valid := fun _ => ⟨Nat.le_refl 0, Nat.zero_lt_one⟩
      complete := fun _ s =>
        ⟨⟨0, Nat.zero_lt_one⟩, Nat.le_refl 0, Nat.le_refl 0, Fin.ext (by omega)⟩
      slot_cap := fun t => by
        have hcount : countFin P (fun _ => decide (0 ≤ t ∧ t < 0)) = 0 :=
          countFin_eq_zero P _ (fun _ => by simp)
        rw [hcount]
        exact Nat.zero_le C }
  else
    have hS2 : S ≥ 2 := by omega
    let m := S - 1
    have hm : m ≥ 1 := by omega
    let W := ceilDiv P C
    { loads := 1 + m * W
      spec := fun k => altSpec S hS2 k.val
      birth := fun p => (p.val / C) * m
      death := fun p => (p.val / C + 1) * m
      window_valid := fun p => by
        have hPW : P ≤ W * C := le_ceilDiv_mul P C hC
        have hp_lt_WC : p.val < W * C := Nat.lt_of_lt_of_le p.isLt hPW
        have hw_lt : p.val / C < W :=
          Nat.div_lt_of_lt_mul (by rw [Nat.mul_comm]; exact hp_lt_WC)
        have hadd1 : (p.val / C + 1) * m = (p.val / C) * m + m := add_one_mul (p.val / C) m
        have h2 : (p.val / C + 1) * m ≤ W * m := Nat.mul_le_mul_right m (by omega)
        have hcomm : W * m = m * W := Nat.mul_comm W m
        omega
      complete := fun p s => by
        have hPW : P ≤ W * C := le_ceilDiv_mul P C hC
        have hp_lt_WC : p.val < W * C := Nat.lt_of_lt_of_le p.isLt hPW
        have hw_lt : p.val / C < W :=
          Nat.div_lt_of_lt_mul (by rw [Nat.mul_comm]; exact hp_lt_WC)
        have hd_lt : (p.val / C + 1) * m < 1 + m * W := by
          have h2 : (p.val / C + 1) * m ≤ W * m := Nat.mul_le_mul_right m (by omega)
          have hcomm : W * m = m * W := Nat.mul_comm W m
          omega
        let w := p.val / C
        have hw_add1 : (w + 1) * m = w * m + m := add_one_mul w m
        have hw_def : w = p.val / C := rfl
        have hd_lt' : (w + 1) * m < 1 + m * W := hd_lt
        by_cases heven : w % 2 = 0
        · by_cases hs : s.val < m
          · let k := w * m + s.val
            have hk_lt : k < 1 + m * W := by omega
            have hk_le : k ≤ (p.val / C + 1) * m := by rw [← hw_def]; omega
            have hk_ge : (p.val / C) * m ≤ k := by rw [← hw_def]; omega
            refine ⟨⟨k, hk_lt⟩, hk_ge, hk_le, ?_⟩
            apply Fin.ext
            simp only [altSpec, altSpecVal]
            have hq : k / m = w := by
              have hdiv : (w * m + s.val) / m = s.val / m + w := by
                rw [Nat.add_comm, Nat.mul_comm]
                exact Nat.add_mul_div_left s.val w (by omega)
              have hsdiv : s.val / m = 0 := Nat.div_eq_of_lt hs
              change (w * m + s.val) / m = w
              omega
            have hr : k % m = s.val := by
              have hmod : (w * m + s.val) % m = s.val % m := by
                rw [Nat.add_comm, Nat.mul_comm]
                exact Nat.add_mul_mod_self_left s.val m w
              change (w * m + s.val) % m = s.val
              rw [hmod, Nat.mod_eq_of_lt hs]
            change (if (k / m) % 2 == 0 then k % m else m - k % m) = s.val
            rw [hq, hr]
            simp [heven]
          · let k := (w + 1) * m
            have hk_lt : k < 1 + m * W := hd_lt'
            have hk_ge : (p.val / C) * m ≤ k := by rw [← hw_def]; omega
            have hk_le : k ≤ (p.val / C + 1) * m := Nat.le_refl k
            refine ⟨⟨k, hk_lt⟩, hk_ge, hk_le, ?_⟩
            apply Fin.ext
            simp only [altSpec, altSpecVal]
            have hq : k / m = w + 1 := Nat.mul_div_cancel (w + 1) (by omega)
            have hr : k % m = 0 := Nat.mul_mod_left (w + 1) m
            change (if (k / m) % 2 == 0 then k % m else m - k % m) = s.val
            rw [hq, hr]
            have hodd : ((w + 1) % 2 == 0) = false := by
              have : (w + 1) % 2 = 1 := by omega
              simp [this]
            simp [hodd]
            omega
        · by_cases hs0 : s.val = 0
          · let k := (w + 1) * m
            have hk_lt : k < 1 + m * W := hd_lt'
            have hk_ge : (p.val / C) * m ≤ k := by rw [← hw_def]; omega
            have hk_le : k ≤ (p.val / C + 1) * m := Nat.le_refl k
            refine ⟨⟨k, hk_lt⟩, hk_ge, hk_le, ?_⟩
            apply Fin.ext
            simp only [altSpec, altSpecVal]
            have hq : k / m = w + 1 := Nat.mul_div_cancel (w + 1) (by omega)
            have hr : k % m = 0 := Nat.mul_mod_left (w + 1) m
            change (if (k / m) % 2 == 0 then k % m else m - k % m) = s.val
            rw [hq, hr]
            have heven2 : ((w + 1) % 2 == 0) = true := by
              have : (w + 1) % 2 = 0 := by omega
              simp [this]
            simp [heven2, hs0]
          · let off := m - s.val
            have hoff : off < m := by omega
            let k := w * m + off
            have hk_lt : k < 1 + m * W := by omega
            have hk_ge : (p.val / C) * m ≤ k := by rw [← hw_def]; omega
            have hk_le : k ≤ (p.val / C + 1) * m := by rw [← hw_def]; omega
            refine ⟨⟨k, hk_lt⟩, hk_ge, hk_le, ?_⟩
            apply Fin.ext
            simp only [altSpec, altSpecVal]
            have hq : k / m = w := by
              have hdiv : (w * m + off) / m = off / m + w := by
                rw [Nat.add_comm, Nat.mul_comm]
                exact Nat.add_mul_div_left off w (by omega)
              have hodiv : off / m = 0 := Nat.div_eq_of_lt hoff
              change (w * m + off) / m = w
              omega
            have hr : k % m = off := by
              have hmod : (w * m + off) % m = off % m := by
                rw [Nat.add_comm, Nat.mul_comm]
                exact Nat.add_mul_mod_self_left off m w
              change (w * m + off) % m = off
              rw [hmod, Nat.mod_eq_of_lt hoff]
            change (if (k / m) % 2 == 0 then k % m else m - k % m) = s.val
            rw [hq, hr]
            have hodd : (w % 2 == 0) = false := by
              have : w % 2 = 1 := by omega
              simp [this]
            simp [hodd]
            omega
      slot_cap := fun t => by
        apply countFin_le_of_inj_pred
          (fun p : Fin P => decide ((p.val / C) * m ≤ t ∧ t < (p.val / C + 1) * m))
          (fun p : Fin P => ⟨p.val % C, Nat.mod_lt p.val (by omega)⟩)
        intro p1 p2 hp1 hp2 hmod
        simp only [decide_eq_true_eq] at hp1 hp2
        have hmod_val : p1.val % C = p2.val % C := congrArg Fin.val hmod
        have hq1 : t / m = p1.val / C := div_eq_of_bounds hm hp1.1 hp1.2
        have hq2 : t / m = p2.val / C := div_eq_of_bounds hm hp2.1 hp2.2
        have hd1 := Nat.div_add_mod p1.val C
        have hd2 := Nat.div_add_mod p2.val C
        exact Fin.ext (by rw [← hd1, ← hd2, ← hq1, hq2, hmod_val]) }

/-- Exact tightness: the explicit alternating schedule achieves `loads = minLoads S P C`. -/
theorem altSchedule_optimal (S P C : Nat) (hS : S ≥ 1) (hP : P ≥ 1) (hC : C ≥ 1) :
    (altSchedule S P C hS hP hC).loads = minLoads S P C := by
  unfold altSchedule minLoads
  split
  · next hS1 => subst hS1; simp
  · rfl

-- ============================================================================
-- 5. Exact Numerical Instantiations (`49 -> 46` Identity Reduction)
-- ============================================================================

theorem loads_17_8_3 : minLoads 17 8 3 = 49 := by decide

theorem loads_16_8_3_after_identity : minLoads 16 8 3 = 46 := by decide

/-- Identity elimination of `merged_rh_ns_orth.sp` (`17 -> 16`) strictly saves `3` loads. -/
theorem identity_elimination_saves_3 :
    minLoads 17 8 3 - minLoads 16 8 3 = 3 ∧ minLoads 16 8 3 < minLoads 17 8 3 := by
  decide

theorem loads_17_8_4 : minLoads 17 8 4 = 33 := by decide
theorem loads_16_8_4 : minLoads 16 8 4 = 31 := by decide
theorem loads_17_8_1 : minLoads 17 8 1 = 129 := by decide
theorem loads_16_8_1 : minLoads 16 8 1 = 121 := by decide

-- ============================================================================
-- 6. Selective Routing Bounds (Milestone IV + VI)
-- ============================================================================

def totalSelectiveLoads {P : Nat} (selected : Fin P → List Nat) : Nat :=
  sumFin P (fun p => (selected p).length)

theorem selective_routing_upper_bound {P k : Nat} (selected : Fin P → List Nat)
    (hcap : ∀ p : Fin P, (selected p).length ≤ k) :
    totalSelectiveLoads selected ≤ P * k :=
  sumFin_le_mul P k (fun p => (selected p).length) hcap

theorem selective_routing_8_k3 (selected : Fin 8 → List Nat)
    (hcap : ∀ p : Fin 8, (selected p).length ≤ 3) :
    totalSelectiveLoads selected ≤ 24 :=
  selective_routing_upper_bound selected hcap

theorem selective_routing_8_k2 (selected : Fin 8 → List Nat)
    (hcap : ∀ p : Fin 8, (selected p).length ≤ 2) :
    totalSelectiveLoads selected ≤ 16 :=
  selective_routing_upper_bound selected hcap

theorem selective_routing_8_k1 (selected : Fin 8 → List Nat)
    (hcap : ∀ p : Fin 8, (selected p).length ≤ 1) :
    totalSelectiveLoads selected ≤ 8 :=
  selective_routing_upper_bound selected hcap

theorem selective_strictly_below_full_batch :
    8 < 16 ∧ 16 < 24 ∧ 24 < minLoads 16 8 3 ∧ minLoads 16 8 3 < minLoads 17 8 3 := by
  decide

/-- Batch subset monotonicity: when only `S_act ≤ S` specialists are required across the batch,
    optimal loads never increase (`minLoads S_act P C ≤ minLoads S P C`). -/
theorem minLoads_mono_subset (S_act S P C : Nat) (hle : S_act ≤ S) :
    minLoads S_act P C ≤ minLoads S P C := by
  unfold minLoads
  have hsub : S_act - 1 ≤ S - 1 := Nat.sub_le_sub_right hle 1
  have hmul : (S_act - 1) * ceilDiv P C ≤ (S - 1) * ceilDiv P C :=
    Nat.mul_le_mul_right (ceilDiv P C) hsub
  omega

/-- Explicit subset specialization via indicator predicate `req : Fin S → Bool`. -/
theorem minLoads_active_subset_le (S P C : Nat) (req : Fin S → Bool) :
    minLoads (countFin S req) P C ≤ minLoads S P C :=
  minLoads_mono_subset (countFin S req) S P C (countFin_le_n S req)

theorem minLoads_strict_subset (S_act S P C : Nat)
    (hact : S_act ≥ 1) (hlt : S_act < S) (hP : P ≥ 1) (hC : C ≥ 1) :
    minLoads S_act P C < minLoads S P C := by
  unfold minLoads
  have hW : ceilDiv P C ≥ 1 := ceilDiv_pos P C hP hC
  have hsub : S_act - 1 + 1 ≤ S - 1 := by omega
  have hmul : (S_act - 1 + 1) * ceilDiv P C ≤ (S - 1) * ceilDiv P C :=
    Nat.mul_le_mul_right (ceilDiv P C) hsub
  have hadd1 : (S_act - 1 + 1) * ceilDiv P C = (S_act - 1) * ceilDiv P C + ceilDiv P C :=
    add_one_mul (S_act - 1) (ceilDiv P C)
  omega

-- ============================================================================
-- 7. Broken-Model Negative Controls
-- ============================================================================

/-- Negative control 1: `45` loads is provably IMPOSSIBLE for `(16, 8, 3)`. -/
theorem neg_ctrl_45_impossible_for_16_8_3 :
    ¬ ∃ sched : ValidSchedule 16 8 3, sched.loads = 45 := by
  rintro ⟨sched, h45⟩
  have hlb := schedule_lower_bound (S := 16) (P := 8) (C := 3)
    (by decide) (by decide) (by decide) sched
  rw [loads_16_8_3_after_identity, h45] at hlb
  omega

/-- Negative control 2: `48` loads is provably IMPOSSIBLE for `(17, 8, 3)`. -/
theorem neg_ctrl_48_impossible_for_17_8_3 :
    ¬ ∃ sched : ValidSchedule 17 8 3, sched.loads = 48 := by
  rintro ⟨sched, h48⟩
  have hlb := schedule_lower_bound (S := 17) (P := 8) (C := 3)
    (by decide) (by decide) (by decide) sched
  rw [loads_17_8_3, h48] at hlb
  omega

/-- Negative control 3: violating `C ≥ 1` (`C = 0`) makes scheduling impossible whenever
    `S ≥ 2` and `P ≥ 1` (proving `C ≥ 1` is non-vacuous). -/
theorem neg_ctrl_zero_slots_unschedulable (S P : Nat) (hS : S ≥ 2) (hP : P ≥ 1) :
    ¬ ∃ _ : ValidSchedule S P 0, True := by
  rintro ⟨sched, _⟩
  let p0 : Fin P := ⟨0, by omega⟩
  have hspan := prompt_span_ge_S sched p0
  have hcap := sched.slot_cap (sched.birth p0)
  have hlive : decide (sched.birth p0 ≤ sched.birth p0 ∧ sched.birth p0 < sched.death p0) = true := by
    simp only [decide_eq_true_eq]
    omega
  have hcov := countFin_le_sum_buckets P 1
    (fun p => decide (p = p0))
    (fun _ => ⟨0, Nat.zero_lt_one⟩)
    (fun _ p => decide (sched.birth p ≤ sched.birth p0 ∧ sched.birth p0 < sched.death p))
    (fun p hp => by
      simp only [decide_eq_true_eq] at hp
      subst hp
      exact hlive)
  rw [countFin_singleton P p0] at hcov
  simp only [sumFin, Nat.zero_add] at hcov
  omega

/-- Negative control 4: omitting a required specialist (`spec` never loads specialist `S - 1`)
    violates completeness for any `S ≥ 1, P ≥ 1`. -/
theorem neg_ctrl_omitted_specialist_invalid (S P L : Nat) (hS : S ≥ 1) (hP : P ≥ 1)
    (spec : Fin L → Fin S)
    (homit : ∀ k : Fin L, (spec k).val < S - 1) :
    ¬ (∀ (_p : Fin P) (s : Fin S), ∃ k : Fin L, spec k = s) := by
  intro hcomp
  obtain ⟨k, hk⟩ := hcomp ⟨0, by omega⟩ ⟨S - 1, by omega⟩
  have hlt := homit k
  have hval := congrArg Fin.val hk
  simp only at hval
  omega

-- ============================================================================
-- 8. Axiom Audit (#print axioms on every exported theorem)
-- ============================================================================

#print axioms le_of_fin_inj
#print axioms prompt_span_ge_S
#print axioms schedule_lower_bound
#print axioms altSchedule_optimal
#print axioms loads_17_8_3
#print axioms loads_16_8_3_after_identity
#print axioms identity_elimination_saves_3
#print axioms loads_17_8_4
#print axioms loads_16_8_4
#print axioms loads_17_8_1
#print axioms loads_16_8_1
#print axioms selective_routing_upper_bound
#print axioms selective_routing_8_k3
#print axioms selective_routing_8_k2
#print axioms selective_routing_8_k1
#print axioms selective_strictly_below_full_batch
#print axioms minLoads_mono_subset
#print axioms minLoads_active_subset_le
#print axioms minLoads_strict_subset
#print axioms neg_ctrl_45_impossible_for_16_8_3
#print axioms neg_ctrl_48_impossible_for_17_8_3
#print axioms neg_ctrl_zero_slots_unschedulable
#print axioms neg_ctrl_omitted_specialist_invalid

end OmegaConductor.ScheduleBound
