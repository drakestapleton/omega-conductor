/-!
# Rank1Locality.lean — Rank-1 Dormant Feature Locality & Exact Reversibility (Step C)

Model-to-system link:
- Models the single rank-1 FFN down-projection edit `W_D := e_j v^T` written to row `j`
  (byte offset `9,443,376 + j * 3,072`) of the zero-delta substrate `merged_rh_ns_orth.sp`
  (`OLLMSP01`, `D = 384, F = 1536`, `W_O = 0`, `W_D_0 = 0`, `gf = gf_parent`) in
  `omega-conductor/om/core/substrate_lab.om`.
- Proves all four core properties polymorphically over any ordered commutative ring / ordered
  field (and instantiates a verified, self-contained rational field `Q` so the typeclass is
  provably non-vacuous with zero external dependencies):
  1. `rank1_residual_delta`: `evalHidden(x) = x + h_j(x) · v` exactly.
  2. `rank1_zero_collateral`: whenever dormant neuron `h_j(x) = 0`, `evalEdited(x) = evalParent(x)`
     for ANY downstream projection `finalProj` (including nonlinear RMSNorm + tied unembedding).
  3. `rank1_exact_reversibility`: subtracting `e_j v^T` (or zeroing row `j`) restores the
     exact zero-delta substrate identically.
  4. `rank1_margin_flip` (and positive-RMSNorm-scale-invariant `rank1_margin_flip_scaled`):
     if `h_j(x) > 0` and `⟨v, w_pos - w_neg⟩ > (s_neg - s_pos) / h_j(x)`, then the edited
     logit margin strictly flips to `pos > neg` without modifying the shared foundation.

Audit compliance (2026-11-28):
- `sorry_count = 0`
- `native_decide_count = 0`
- Standard Lean 4 core axioms only (verified via `#print axioms` on every exported theorem)
- Broken-model negative controls included for nonzero collateral (`h_j(x) ≠ 0, v ≠ 0`),
  failed margin threshold (`⟨v, w_pos - w_neg⟩ ≤ (s_neg - s_pos) / h_j(x)`), and
  flipped-sign `-v` regression.
-/

namespace OmegaConductor.Rank1Locality

-- ============================================================================
-- 1. Ordered Commutative Ring & Ordered Field Interfaces + Exact Rational `Q`
-- ============================================================================

class OrderedRing (α : Type) where
  zero      : α
  one       : α
  add       : α → α → α
  neg       : α → α
  sub       : α → α → α
  mul       : α → α → α
  lt        : α → α → Prop
  add_comm  : ∀ a b : α, add a b = add b a
  add_assoc : ∀ a b c : α, add (add a b) c = add a (add b c)
  add_zero  : ∀ a : α, add a zero = a
  zero_add  : ∀ a : α, add zero a = a
  add_neg   : ∀ a : α, add a (neg a) = zero
  sub_def   : ∀ a b : α, sub a b = add a (neg b)
  mul_comm  : ∀ a b : α, mul a b = mul b a
  mul_assoc : ∀ a b c : α, mul (mul a b) c = mul a (mul b c)
  mul_zero  : ∀ a : α, mul a zero = zero
  zero_mul  : ∀ a : α, mul zero a = zero
  mul_add   : ∀ a b c : α, mul a (add b c) = add (mul a b) (mul a c)
  add_mul   : ∀ a b c : α, mul (add a b) c = add (mul a c) (mul b c)
  mul_neg   : ∀ a b : α, mul a (neg b) = neg (mul a b)
  lt_iff_sub_pos : ∀ a b : α, lt a b ↔ lt zero (sub b a)
  add_lt_add_left : ∀ a b c : α, lt a b → lt (add c a) (add c b)
  mul_lt_mul_of_pos_left : ∀ c a b : α, lt zero c → lt a b → lt (mul c a) (mul c b)

class OrderedField (α : Type) extends OrderedRing α where
  div : α → α → α
  mul_div_cancel_of_pos : ∀ a b : α, lt zero b → mul b (div a b) = a

-- Auxiliary algebraic identities for OrderedRing
section RingLemmas
variable {α : Type} [OrderedRing α]

theorem sub_self_eq_zero (a : α) : OrderedRing.sub a a = OrderedRing.zero := by
  rw [OrderedRing.sub_def, OrderedRing.add_neg]

theorem neg_zero_eq : OrderedRing.neg (OrderedRing.zero : α) = OrderedRing.zero := by
  have h1 := OrderedRing.zero_add (OrderedRing.neg (OrderedRing.zero : α))
  have h2 := OrderedRing.add_neg (OrderedRing.zero : α)
  rw [← h1, h2]

theorem sub_zero_eq (a : α) : OrderedRing.sub a OrderedRing.zero = a := by
  rw [OrderedRing.sub_def, neg_zero_eq, OrderedRing.add_zero]

theorem neg_add_cancel_right (a b : α) :
    OrderedRing.add (OrderedRing.sub a b) b = a := by
  rw [OrderedRing.sub_def, OrderedRing.add_assoc, OrderedRing.add_comm (OrderedRing.neg b) b,
      OrderedRing.add_neg, OrderedRing.add_zero]

theorem neg_sub_eq (a b : α) :
    OrderedRing.add (OrderedRing.sub a b) (OrderedRing.sub b a) = OrderedRing.zero := by
  rw [OrderedRing.sub_def, OrderedRing.sub_def]
  calc OrderedRing.add (OrderedRing.add a (OrderedRing.neg b)) (OrderedRing.add b (OrderedRing.neg a))
      = OrderedRing.add a (OrderedRing.add (OrderedRing.neg b) (OrderedRing.add b (OrderedRing.neg a))) :=
          OrderedRing.add_assoc _ _ _
    _ = OrderedRing.add a (OrderedRing.add (OrderedRing.add (OrderedRing.neg b) b) (OrderedRing.neg a)) := by
          rw [OrderedRing.add_assoc]
    _ = OrderedRing.add a (OrderedRing.add OrderedRing.zero (OrderedRing.neg a)) := by
          rw [OrderedRing.add_comm (OrderedRing.neg b) b, OrderedRing.add_neg]
    _ = OrderedRing.add a (OrderedRing.neg a) := by
          rw [OrderedRing.zero_add]
    _ = OrderedRing.zero := OrderedRing.add_neg a

theorem mul_sub_eq (a b c : α) :
    OrderedRing.mul a (OrderedRing.sub b c) =
      OrderedRing.sub (OrderedRing.mul a b) (OrderedRing.mul a c) := by
  rw [OrderedRing.sub_def, OrderedRing.sub_def, OrderedRing.mul_add, OrderedRing.mul_neg]

theorem add_sub_add_eq (a b c d : α) :
    OrderedRing.sub (OrderedRing.add a b) (OrderedRing.add c d) =
      OrderedRing.add (OrderedRing.sub a c) (OrderedRing.sub b d) := by
  have hneg : OrderedRing.neg (OrderedRing.add c d) =
      OrderedRing.add (OrderedRing.neg c) (OrderedRing.neg d) := by
    have hsum : OrderedRing.add (OrderedRing.add c d)
        (OrderedRing.add (OrderedRing.neg c) (OrderedRing.neg d)) = OrderedRing.zero := by
      calc OrderedRing.add (OrderedRing.add c d) (OrderedRing.add (OrderedRing.neg c) (OrderedRing.neg d))
          = OrderedRing.add c (OrderedRing.add d (OrderedRing.add (OrderedRing.neg c) (OrderedRing.neg d))) :=
              OrderedRing.add_assoc _ _ _
        _ = OrderedRing.add c (OrderedRing.add (OrderedRing.neg c) (OrderedRing.add d (OrderedRing.neg d))) := by
              rw [← OrderedRing.add_assoc d, OrderedRing.add_comm d (OrderedRing.neg c), OrderedRing.add_assoc]
        _ = OrderedRing.add c (OrderedRing.add (OrderedRing.neg c) OrderedRing.zero) := by
              rw [OrderedRing.add_neg]
        _ = OrderedRing.add c (OrderedRing.neg c) := by rw [OrderedRing.add_zero]
        _ = OrderedRing.zero := OrderedRing.add_neg c
    have huniq : ∀ x y : α, OrderedRing.add x y = OrderedRing.zero → y = OrderedRing.neg x := by
      intro x y hxy
      calc y = OrderedRing.add OrderedRing.zero y := (OrderedRing.zero_add y).symm
        _ = OrderedRing.add (OrderedRing.add (OrderedRing.neg x) x) y := by
              rw [OrderedRing.add_comm (OrderedRing.neg x) x, OrderedRing.add_neg]
        _ = OrderedRing.add (OrderedRing.neg x) (OrderedRing.add x y) := OrderedRing.add_assoc _ _ _
        _ = OrderedRing.add (OrderedRing.neg x) OrderedRing.zero := by rw [hxy]
        _ = OrderedRing.neg x := OrderedRing.add_zero _
    exact (huniq (OrderedRing.add c d) _ hsum).symm
  rw [OrderedRing.sub_def, OrderedRing.sub_def, OrderedRing.sub_def, hneg]
  calc OrderedRing.add (OrderedRing.add a b) (OrderedRing.add (OrderedRing.neg c) (OrderedRing.neg d))
      = OrderedRing.add a (OrderedRing.add b (OrderedRing.add (OrderedRing.neg c) (OrderedRing.neg d))) :=
          OrderedRing.add_assoc _ _ _
    _ = OrderedRing.add a (OrderedRing.add (OrderedRing.neg c) (OrderedRing.add b (OrderedRing.neg d))) := by
          rw [← OrderedRing.add_assoc b, OrderedRing.add_comm b (OrderedRing.neg c), OrderedRing.add_assoc]
    _ = OrderedRing.add (OrderedRing.add a (OrderedRing.neg c)) (OrderedRing.add b (OrderedRing.neg d)) :=
          (OrderedRing.add_assoc _ _ _).symm

end RingLemmas

-- Concrete OrderedRing instance for `Int`
instance : OrderedRing Int where
  zero      := 0
  one       := 1
  add       := (· + ·)
  neg       := (- ·)
  sub       := (· - ·)
  mul       := (· * ·)
  lt        := (· < ·)
  add_comm  := Int.add_comm
  add_assoc := Int.add_assoc
  add_zero  := Int.add_zero
  zero_add  := Int.zero_add
  add_neg   := Int.add_right_neg
  sub_def   := fun _ _ => Int.sub_eq_add_neg
  mul_comm  := Int.mul_comm
  mul_assoc := Int.mul_assoc
  mul_zero  := Int.mul_zero
  zero_mul  := Int.zero_mul
  mul_add   := Int.mul_add
  add_mul   := Int.add_mul
  mul_neg   := Int.mul_neg
  lt_iff_sub_pos := fun a b => ⟨fun h => by omega, fun h => by omega⟩
  add_lt_add_left := fun _ _ _ h => by omega
  mul_lt_mul_of_pos_left := fun c a b hc hab => Int.mul_lt_mul_of_pos_left hab hc

-- Self-contained Exact Rational Field `Q` witnessing `OrderedField` non-vacuously
structure RawQ where
  num  : Int
  den  : Int
  hpos : 0 < den

def rawQEq (a b : RawQ) : Prop :=
  a.num * b.den = b.num * a.den

private theorem rawQEq_refl (a : RawQ) : rawQEq a a := rfl

private theorem rawQEq_symm {a b : RawQ} (h : rawQEq a b) : rawQEq b a := h.symm

private theorem rawQEq_trans {a b c : RawQ} (hab : rawQEq a b) (hbc : rawQEq b c) :
    rawQEq a c := by
  unfold rawQEq at *
  have h1 : (a.num * c.den) * b.den = (c.num * a.den) * b.den := by
    calc (a.num * c.den) * b.den
        = (a.num * b.den) * c.den := by rw [Int.mul_assoc, Int.mul_comm c.den b.den, ← Int.mul_assoc]
      _ = (b.num * a.den) * c.den := by rw [hab]
      _ = (b.num * c.den) * a.den := by rw [Int.mul_assoc, Int.mul_comm a.den c.den, ← Int.mul_assoc]
      _ = (c.num * b.den) * a.den := by rw [hbc]
      _ = (c.num * a.den) * b.den := by rw [Int.mul_assoc, Int.mul_comm b.den a.den, ← Int.mul_assoc]
  have hbne : b.den ≠ 0 := by have := b.hpos; omega
  exact Int.eq_of_mul_eq_mul_right hbne h1

instance rawQSetoid : Setoid RawQ where
  r := rawQEq
  iseqv := ⟨rawQEq_refl, rawQEq_symm, rawQEq_trans⟩

def Q : Type := Quotient rawQSetoid

def Q.mk (n d : Int) (hd : 0 < d) : Q := Quotient.mk rawQSetoid ⟨n, d, hd⟩
def Q.ofInt (n : Int) : Q := Q.mk n 1 (by omega)

private def rawAdd (a b : RawQ) : RawQ :=
  ⟨a.num * b.den + b.num * a.den, a.den * b.den, Int.mul_pos a.hpos b.hpos⟩

private def rawNeg (a : RawQ) : RawQ :=
  ⟨-a.num, a.den, a.hpos⟩

private def rawMul (a b : RawQ) : RawQ :=
  ⟨a.num * b.num, a.den * b.den, Int.mul_pos a.hpos b.hpos⟩

private def rawDiv (a b : RawQ) : RawQ :=
  if h : 0 < b.num then
    ⟨a.num * b.den, a.den * b.num, Int.mul_pos a.hpos h⟩
  else if h' : b.num < 0 then
    ⟨-(a.num * b.den), a.den * (-b.num), Int.mul_pos a.hpos (by omega)⟩
  else
    ⟨0, 1, by omega⟩

private def rawLt (a b : RawQ) : Prop :=
  a.num * b.den < b.num * a.den

private theorem rawAdd_resp (a1 b1 a2 b2 : RawQ) (ha : rawQEq a1 a2) (hb : rawQEq b1 b2) :
    rawQEq (rawAdd a1 b1) (rawAdd a2 b2) := by
  unfold rawQEq rawAdd at *
  dsimp only
  rw [Int.add_mul, Int.add_mul]
  have h1 : a1.num * b1.den * (a2.den * b2.den) = a2.num * b2.den * (a1.den * b1.den) := by
    calc a1.num * b1.den * (a2.den * b2.den)
        = (a1.num * a2.den) * (b1.den * b2.den) := by
            rw [Int.mul_assoc, ← Int.mul_assoc b1.den a2.den b2.den, Int.mul_comm b1.den a2.den,
                Int.mul_assoc a2.den b1.den b2.den, ← Int.mul_assoc]
      _ = (a2.num * a1.den) * (b1.den * b2.den) := by rw [ha]
      _ = a2.num * b2.den * (a1.den * b1.den) := by
            rw [Int.mul_assoc, Int.mul_comm b1.den b2.den, ← Int.mul_assoc a1.den b2.den b1.den,
                Int.mul_comm a1.den b2.den, Int.mul_assoc b2.den a1.den b1.den, ← Int.mul_assoc]
  have h2 : b1.num * a1.den * (a2.den * b2.den) = b2.num * a2.den * (a1.den * b1.den) := by
    calc b1.num * a1.den * (a2.den * b2.den)
        = (b1.num * b2.den) * (a1.den * a2.den) := by
            rw [Int.mul_assoc, Int.mul_comm a2.den b2.den, ← Int.mul_assoc a1.den b2.den a2.den,
                Int.mul_comm a1.den b2.den, Int.mul_assoc b2.den a1.den a2.den, ← Int.mul_assoc]
      _ = (b2.num * b1.den) * (a1.den * a2.den) := by rw [hb]
      _ = b2.num * a2.den * (a1.den * b1.den) := by
            rw [Int.mul_assoc, Int.mul_comm a1.den a2.den, ← Int.mul_assoc b1.den a2.den a1.den,
                Int.mul_comm b1.den a2.den, Int.mul_assoc a2.den b1.den a1.den, ← Int.mul_assoc,
                Int.mul_comm b1.den a1.den]
  rw [h1, h2]

private theorem rawNeg_resp (a b : RawQ) (h : rawQEq a b) : rawQEq (rawNeg a) (rawNeg b) := by
  unfold rawQEq rawNeg at *
  dsimp only
  rw [Int.neg_mul, Int.neg_mul, h]

private theorem rawMul_resp (a1 b1 a2 b2 : RawQ) (ha : rawQEq a1 a2) (hb : rawQEq b1 b2) :
    rawQEq (rawMul a1 b1) (rawMul a2 b2) := by
  unfold rawQEq rawMul at *
  dsimp only
  calc a1.num * b1.num * (a2.den * b2.den)
      = (a1.num * a2.den) * (b1.num * b2.den) := by
          rw [Int.mul_assoc, ← Int.mul_assoc b1.num a2.den b2.den, Int.mul_comm b1.num a2.den,
              Int.mul_assoc a2.den b1.num b2.den, ← Int.mul_assoc]
    _ = (a2.num * a1.den) * (b2.num * b1.den) := by rw [ha, hb]
    _ = a2.num * b2.num * (a1.den * b1.den) := by
          rw [Int.mul_assoc, ← Int.mul_assoc a1.den b2.num b1.den, Int.mul_comm a1.den b2.num,
              Int.mul_assoc b2.num a1.den b1.den, ← Int.mul_assoc]

private theorem rawDiv_resp (a1 b1 a2 b2 : RawQ) (ha : rawQEq a1 a2) (hb : rawQEq b1 b2) :
    rawQEq (rawDiv a1 b1) (rawDiv a2 b2) := by
  unfold rawQEq rawDiv at *
  have hsign_pos : 0 < b1.num ↔ 0 < b2.num := by
    constructor
    · intro h1
      have hmul : 0 < b1.num * b2.den := Int.mul_pos h1 b2.hpos
      rw [hb] at hmul
      exact Int.pos_of_mul_pos_left hmul (by have := b1.hpos; omega)
    · intro h2
      have hmul : 0 < b2.num * b1.den := Int.mul_pos h2 b1.hpos
      rw [← hb] at hmul
      exact Int.pos_of_mul_pos_left hmul (by have := b2.hpos; omega)
  have hsign_neg : b1.num < 0 ↔ b2.num < 0 := by
    constructor
    · intro h1
      have hmul : 0 < (-b1.num) * b2.den := Int.mul_pos (by omega) b2.hpos
      have heq : (-b1.num) * b2.den = (-b2.num) * b1.den := by
        rw [Int.neg_mul, Int.neg_mul, hb]
      rw [heq] at hmul
      have hpos := Int.pos_of_mul_pos_left hmul (by have := b1.hpos; omega)
      omega
    · intro h2
      have hmul : 0 < (-b2.num) * b1.den := Int.mul_pos (by omega) b1.hpos
      have heq : (-b2.num) * b1.den = (-b1.num) * b2.den := by
        rw [Int.neg_mul, Int.neg_mul, hb]
      rw [heq] at hmul
      have hpos := Int.pos_of_mul_pos_left hmul (by have := b2.hpos; omega)
      omega
  split
  · next h1 =>
    have h2 : 0 < b2.num := hsign_pos.mp h1
    simp only [h2, ↓reduceDIte]
    calc a1.num * b1.den * (a2.den * b2.num)
        = (a1.num * a2.den) * (b2.num * b1.den) := by
            rw [Int.mul_assoc, ← Int.mul_assoc b1.den a2.den b2.num, Int.mul_comm b1.den a2.den,
                Int.mul_assoc a2.den b1.den b2.num, Int.mul_comm b1.den b2.num, ← Int.mul_assoc]
      _ = (a2.num * a1.den) * (b1.num * b2.den) := by rw [ha, hb]
      _ = a2.num * b2.den * (a1.den * b1.num) := by
            rw [Int.mul_assoc, Int.mul_comm b1.num b2.den, ← Int.mul_assoc a1.den b2.den b1.num,
                Int.mul_comm a1.den b2.den, Int.mul_assoc b2.den a1.den b1.num, ← Int.mul_assoc]
  · next h1 =>
    have h2 : ¬ 0 < b2.num := fun hc => h1 (hsign_pos.mpr hc)
    simp only [h2, ↓reduceDIte]
    split
    · next h1n =>
      have h2n : b2.num < 0 := hsign_neg.mp h1n
      simp only [h2n, ↓reduceDIte]
      rw [Int.neg_mul, Int.neg_mul, Int.mul_neg, Int.mul_neg, Int.mul_neg, Int.mul_neg]
      have hcore : a1.num * b1.den * (a2.den * b2.num) = a2.num * b2.den * (a1.den * b1.num) := by
        calc a1.num * b1.den * (a2.den * b2.num)
            = (a1.num * a2.den) * (b2.num * b1.den) := by
                rw [Int.mul_assoc, ← Int.mul_assoc b1.den a2.den b2.num, Int.mul_comm b1.den a2.den,
                    Int.mul_assoc a2.den b1.den b2.num, Int.mul_comm b1.den b2.num, ← Int.mul_assoc]
          _ = (a2.num * a1.den) * (b1.num * b2.den) := by rw [ha, hb]
          _ = a2.num * b2.den * (a1.den * b1.num) := by
                rw [Int.mul_assoc, Int.mul_comm b1.num b2.den, ← Int.mul_assoc a1.den b2.den b1.num,
                    Int.mul_comm a1.den b2.den, Int.mul_assoc b2.den a1.den b1.num, ← Int.mul_assoc]
      rw [hcore]
    · next h1n =>
      have h2n : ¬ b2.num < 0 := fun hc => h1n (hsign_neg.mpr hc)
      simp only [h2n, ↓reduceDIte]

private theorem rawLt_resp_mp (a1 b1 a2 b2 : RawQ) (ha : rawQEq a1 a2) (hb : rawQEq b1 b2)
    (hlt : rawLt a1 b1) : rawLt a2 b2 := by
  unfold rawQEq rawLt at *
  have hd : 0 < a1.den * b1.den := Int.mul_pos a1.hpos b1.hpos
  have hd2 : 0 < a2.den * b2.den := Int.mul_pos a2.hpos b2.hpos
  have hmul : (a1.num * b1.den) * (a2.den * b2.den) < (b1.num * a1.den) * (a2.den * b2.den) :=
    Int.mul_lt_mul_of_pos_right hlt hd2
  have hlhs : (a1.num * b1.den) * (a2.den * b2.den) = (a2.num * b2.den) * (a1.den * b1.den) := by
    calc (a1.num * b1.den) * (a2.den * b2.den)
        = (a1.num * a2.den) * (b1.den * b2.den) := by
            rw [Int.mul_assoc, ← Int.mul_assoc b1.den a2.den b2.den, Int.mul_comm b1.den a2.den,
                Int.mul_assoc a2.den b1.den b2.den, ← Int.mul_assoc]
      _ = (a2.num * a1.den) * (b1.den * b2.den) := by rw [ha]
      _ = (a2.num * b2.den) * (a1.den * b1.den) := by
            rw [Int.mul_assoc, Int.mul_comm b1.den b2.den, ← Int.mul_assoc a1.den b2.den b1.den,
                Int.mul_comm a1.den b2.den, Int.mul_assoc b2.den a1.den b1.den, ← Int.mul_assoc]
  have hrhs : (b1.num * a1.den) * (a2.den * b2.den) = (b2.num * a2.den) * (a1.den * b1.den) := by
    calc (b1.num * a1.den) * (a2.den * b2.den)
        = (b1.num * b2.den) * (a1.den * a2.den) := by
            rw [Int.mul_assoc, Int.mul_comm a2.den b2.den, ← Int.mul_assoc a1.den b2.den a2.den,
                Int.mul_comm a1.den b2.den, Int.mul_assoc b2.den a1.den a2.den, ← Int.mul_assoc]
      _ = (b2.num * b1.den) * (a1.den * a2.den) := by rw [hb]
      _ = (b2.num * a2.den) * (a1.den * b1.den) := by
            rw [Int.mul_assoc, Int.mul_comm a1.den a2.den, ← Int.mul_assoc b1.den a2.den a1.den,
                Int.mul_comm b1.den a2.den, Int.mul_assoc a2.den b1.den a1.den, ← Int.mul_assoc,
                Int.mul_comm b1.den a1.den]
  rw [hlhs, hrhs] at hmul
  exact Int.lt_of_mul_lt_mul_right hmul (Int.le_of_lt hd)

def Q.add : Q → Q → Q :=
  Quotient.lift₂ (fun a b => Quotient.mk rawQSetoid (rawAdd a b))
    (fun a1 b1 a2 b2 ha hb => Quotient.sound (rawAdd_resp a1 b1 a2 b2 ha hb))

def Q.neg : Q → Q :=
  Quotient.lift (fun a => Quotient.mk rawQSetoid (rawNeg a))
    (fun a b h => Quotient.sound (rawNeg_resp a b h))

def Q.sub (a b : Q) : Q := Q.add a (Q.neg b)

def Q.mul : Q → Q → Q :=
  Quotient.lift₂ (fun a b => Quotient.mk rawQSetoid (rawMul a b))
    (fun a1 b1 a2 b2 ha hb => Quotient.sound (rawMul_resp a1 b1 a2 b2 ha hb))

def Q.div : Q → Q → Q :=
  Quotient.lift₂ (fun a b => Quotient.mk rawQSetoid (rawDiv a b))
    (fun a1 b1 a2 b2 ha hb => Quotient.sound (rawDiv_resp a1 b1 a2 b2 ha hb))

def Q.lt : Q → Q → Prop :=
  Quotient.lift₂ rawLt (fun a1 b1 a2 b2 ha hb =>
    propext ⟨rawLt_resp_mp a1 b1 a2 b2 ha hb,
             rawLt_resp_mp a2 b2 a1 b1 (rawQEq_symm ha) (rawQEq_symm hb)⟩)

instance : OrderedField Q where
  zero := Q.ofInt 0
  one  := Q.ofInt 1
  add  := Q.add
  neg  := Q.neg
  sub  := Q.sub
  mul  := Q.mul
  div  := Q.div
  lt   := Q.lt
  add_comm := fun a b => Quotient.inductionOn₂ a b fun x y => Quotient.sound (by
    change rawQEq _ _; unfold rawQEq rawAdd; dsimp only
    rw [Int.add_comm (x.num * y.den), Int.mul_comm y.den x.den])
  add_assoc := fun a b c => Quotient.inductionOn₃ a b c fun x y z => Quotient.sound (by
    change rawQEq _ _; unfold rawQEq rawAdd; dsimp only
    simp only [Int.add_mul]
    have h1 : x.num * y.den * z.den * (x.den * (y.den * z.den)) =
              x.num * (y.den * z.den) * (x.den * y.den * z.den) := by ac_rfl
    have h2 : y.num * x.den * z.den * (x.den * (y.den * z.den)) =
              y.num * z.den * x.den * (x.den * y.den * z.den) := by ac_rfl
    have h3 : z.num * (x.den * y.den) * (x.den * (y.den * z.den)) =
              z.num * y.den * x.den * (x.den * y.den * z.den) := by ac_rfl
    omega)
  add_zero := fun a => Quotient.inductionOn a fun x => Quotient.sound (by
    change rawQEq _ _; unfold rawQEq rawAdd; dsimp only
    rw [Int.mul_one, Int.zero_mul, Int.add_zero, Int.mul_one])
  zero_add := fun a => Quotient.inductionOn a fun x => Quotient.sound (by
    change rawQEq _ _; unfold rawQEq rawAdd; dsimp only
    rw [Int.zero_mul, Int.zero_add, Int.mul_one, Int.one_mul])
  add_neg := fun a => Quotient.inductionOn a fun x => Quotient.sound (by
    change rawQEq _ _; unfold rawQEq rawAdd rawNeg; dsimp only
    rw [Int.neg_mul, Int.add_right_neg, Int.zero_mul, Int.zero_mul])
  sub_def := fun _ _ => rfl
  mul_comm := fun a b => Quotient.inductionOn₂ a b fun x y => Quotient.sound (by
    change rawQEq _ _; unfold rawQEq rawMul; dsimp only
    rw [Int.mul_comm x.num y.num, Int.mul_comm x.den y.den])
  mul_assoc := fun a b c => Quotient.inductionOn₃ a b c fun x y z => Quotient.sound (by
    change rawQEq _ _; unfold rawQEq rawMul; dsimp only
    rw [Int.mul_assoc x.num y.num z.num, Int.mul_assoc x.den y.den z.den])
  mul_zero := fun a => Quotient.inductionOn a fun x => Quotient.sound (by
    change rawQEq _ _; unfold rawQEq rawMul; dsimp only
    rw [Int.mul_zero, Int.zero_mul, Int.zero_mul])
  zero_mul := fun a => Quotient.inductionOn a fun x => Quotient.sound (by
    change rawQEq _ _; unfold rawQEq rawMul; dsimp only
    rw [Int.zero_mul, Int.zero_mul, Int.zero_mul])
  mul_add := fun a b c => Quotient.inductionOn₃ a b c fun x y z => Quotient.sound (by
    change rawQEq _ _; unfold rawQEq rawMul rawAdd; dsimp only
    simp only [Int.mul_add, Int.add_mul]
    have h1 : x.num * (y.num * z.den) * (x.den * y.den * (x.den * z.den)) =
              x.num * y.num * (x.den * z.den) * (x.den * (y.den * z.den)) := by ac_rfl
    have h2 : x.num * (z.num * y.den) * (x.den * y.den * (x.den * z.den)) =
              x.num * z.num * (x.den * y.den) * (x.den * (y.den * z.den)) := by ac_rfl
    omega)
  add_mul := fun a b c => Quotient.inductionOn₃ a b c fun x y z => Quotient.sound (by
    change rawQEq _ _; unfold rawQEq rawMul rawAdd; dsimp only
    simp only [Int.add_mul]
    have h1 : x.num * y.den * z.num * (x.den * z.den * (y.den * z.den)) =
              x.num * z.num * (y.den * z.den) * (x.den * y.den * z.den) := by ac_rfl
    have h2 : y.num * x.den * z.num * (x.den * z.den * (y.den * z.den)) =
              y.num * z.num * (x.den * z.den) * (x.den * y.den * z.den) := by ac_rfl
    omega)
  mul_neg := fun a b => Quotient.inductionOn₂ a b fun x y => Quotient.sound (by
    change rawQEq _ _; unfold rawQEq rawMul rawNeg; dsimp only
    rw [Int.mul_neg])
  lt_iff_sub_pos := fun a b => Quotient.inductionOn₂ a b fun x y => by
    change rawLt x y ↔ rawLt ⟨0, 1, by omega⟩ (rawAdd y (rawNeg x))
    unfold rawLt rawAdd rawNeg; dsimp only
    rw [Int.zero_mul, Int.mul_one, Int.neg_mul]
    omega
  add_lt_add_left := fun a b c => Quotient.inductionOn₃ a b c fun x y z h => by
    change rawLt x y at h
    change rawLt (rawAdd z x) (rawAdd z y)
    unfold rawLt rawAdd at *; dsimp only
    rw [Int.add_mul, Int.add_mul]
    have hzd : 0 < z.den * z.den := Int.mul_pos z.hpos z.hpos
    have hlt := Int.mul_lt_mul_of_pos_right h hzd
    have hsame : z.num * x.den * (z.den * y.den) = z.num * y.den * (z.den * x.den) := by
      calc z.num * x.den * (z.den * y.den)
          = z.num * (x.den * (z.den * y.den)) := Int.mul_assoc _ _ _
        _ = z.num * (y.den * (z.den * x.den)) := by
              congr 1
              rw [← Int.mul_assoc, Int.mul_comm x.den z.den, Int.mul_assoc z.den x.den y.den,
                  Int.mul_comm x.den y.den, ← Int.mul_assoc, Int.mul_comm z.den y.den, Int.mul_assoc]
        _ = z.num * y.den * (z.den * x.den) := (Int.mul_assoc _ _ _).symm
    have hlhs : x.num * z.den * (z.den * y.den) = (x.num * y.den) * (z.den * z.den) := by
      calc x.num * z.den * (z.den * y.den)
          = x.num * (z.den * (z.den * y.den)) := Int.mul_assoc _ _ _
        _ = x.num * (y.den * (z.den * z.den)) := by
              congr 1; rw [Int.mul_comm z.den y.den, ← Int.mul_assoc, Int.mul_comm z.den y.den, Int.mul_assoc]
        _ = (x.num * y.den) * (z.den * z.den) := (Int.mul_assoc _ _ _).symm
    have hrhs : y.num * z.den * (z.den * x.den) = (y.num * x.den) * (z.den * z.den) := by
      calc y.num * z.den * (z.den * x.den)
          = y.num * (z.den * (z.den * x.den)) := Int.mul_assoc _ _ _
        _ = y.num * (x.den * (z.den * z.den)) := by
              congr 1; rw [Int.mul_comm z.den x.den, ← Int.mul_assoc, Int.mul_comm z.den x.den, Int.mul_assoc]
        _ = (y.num * x.den) * (z.den * z.den) := (Int.mul_assoc _ _ _).symm
    omega
  mul_lt_mul_of_pos_left := fun c a b hc hab => Quotient.inductionOn₃ c a b (fun z x y hz hxy => by
    change rawLt ⟨0, 1, by omega⟩ z at hz
    change rawLt x y at hxy
    change rawLt (rawMul z x) (rawMul z y)
    unfold rawLt rawMul at *; dsimp only
    rw [Int.zero_mul, Int.mul_one] at hz
    have hpos : 0 < z.num * z.den := Int.mul_pos hz z.hpos
    have hmul := Int.mul_lt_mul_of_pos_left hxy hpos
    have hlhs : z.num * x.num * (z.den * y.den) = (z.num * z.den) * (x.num * y.den) := by
      rw [Int.mul_assoc, ← Int.mul_assoc x.num z.den y.den, Int.mul_comm x.num z.den,
          Int.mul_assoc z.den x.num y.den, ← Int.mul_assoc]
    have hrhs : z.num * y.num * (z.den * x.den) = (z.num * z.den) * (y.num * x.den) := by
      rw [Int.mul_assoc, ← Int.mul_assoc y.num z.den x.den, Int.mul_comm y.num z.den,
          Int.mul_assoc z.den y.num x.den, ← Int.mul_assoc]
    rw [hlhs, hrhs]
    exact hmul) hc hab
  mul_div_cancel_of_pos := fun a b hb => Quotient.inductionOn₂ a b (fun x y hy => Quotient.sound (by
    change rawLt ⟨0, 1, by omega⟩ y at hy
    unfold rawLt at hy; dsimp only at hy
    rw [Int.zero_mul, Int.mul_one] at hy
    change rawQEq _ _; unfold rawQEq rawMul rawDiv
    simp only [hy, ↓reduceDIte]
    ac_rfl)) hb

-- ============================================================================
-- 2. Vector, Matrix, Dot Product & Rank-1 Matrix Algebra
-- ============================================================================

abbrev Vec (α : Type) (n : Nat) := Fin n → α
abbrev Mat (α : Type) (m n : Nat) := Fin m → Fin n → α

def zeroVec {α : Type} [OrderedRing α] (n : Nat) : Vec α n :=
  fun _ => OrderedRing.zero

def zeroMat {α : Type} [OrderedRing α] (m n : Nat) : Mat α m n :=
  fun _ _ => OrderedRing.zero

def vecAdd {α : Type} [OrderedRing α] {n : Nat} (u v : Vec α n) : Vec α n :=
  fun i => OrderedRing.add (u i) (v i)

def vecSub {α : Type} [OrderedRing α] {n : Nat} (u v : Vec α n) : Vec α n :=
  fun i => OrderedRing.sub (u i) (v i)

def vecScale {α : Type} [OrderedRing α] {n : Nat} (c : α) (v : Vec α n) : Vec α n :=
  fun i => OrderedRing.mul c (v i)

def matAdd {α : Type} [OrderedRing α] {m n : Nat} (A B : Mat α m n) : Mat α m n :=
  fun r c => OrderedRing.add (A r c) (B r c)

def matSub {α : Type} [OrderedRing α] {m n : Nat} (A B : Mat α m n) : Mat α m n :=
  fun r c => OrderedRing.sub (A r c) (B r c)

/-- Rank-1 single-row matrix `e_j v^T`: row `j` is `v`, every other row is `0`. -/
def rank1Mat {α : Type} [OrderedRing α] {F D : Nat} (j : Fin F) (v : Vec α D) : Mat α F D :=
  fun r c => if r = j then v c else OrderedRing.zero

/-- Zeroing row `j` of a matrix (exact inverse of writing row `j` onto a zero substrate). -/
def zeroRow {α : Type} [OrderedRing α] {F D : Nat} (W : Mat α F D) (j : Fin F) : Mat α F D :=
  fun r c => if r = j then OrderedRing.zero else W r c

def finSum {α : Type} [OrderedRing α] : (n : Nat) → (Fin n → α) → α
  | 0, _     => OrderedRing.zero
  | n + 1, f => OrderedRing.add (finSum n (fun i => f i.castSucc)) (f (Fin.last n))

def dot {α : Type} [OrderedRing α] {n : Nat} (u v : Vec α n) : α :=
  finSum n (fun i => OrderedRing.mul (u i) (v i))

def vecMatMul {α : Type} [OrderedRing α] {m n : Nat} (u : Vec α m) (W : Mat α m n) : Vec α n :=
  fun c => finSum m (fun r => OrderedRing.mul (u r) (W r c))

theorem finSum_all_zero {α : Type} [OrderedRing α] (n : Nat) (f : Fin n → α)
    (hf : ∀ i, f i = OrderedRing.zero) : finSum n f = OrderedRing.zero := by
  induction n with
  | zero => rfl
  | succ k ih =>
    simp only [finSum]
    rw [ih (fun i => f i.castSucc) (fun i => hf i.castSucc), hf (Fin.last k), OrderedRing.add_zero]

theorem finSum_single {α : Type} [OrderedRing α] (n : Nat) (j : Fin n) (f : Fin n → α)
    (hf : ∀ r : Fin n, r ≠ j → f r = OrderedRing.zero) :
    finSum n f = f j := by
  induction n with
  | zero => exact Fin.elim0 j
  | succ k ih =>
    simp only [finSum]
    revert hf
    refine Fin.lastCases ?_ ?_ j
    · intro hf
      have hz : finSum k (fun i => f i.castSucc) = OrderedRing.zero := by
        apply finSum_all_zero
        intro i
        apply hf i.castSucc
        intro heq
        have hval := congrArg Fin.val heq
        simp only [Fin.val_castSucc, Fin.val_last] at hval
        omega
      rw [hz, OrderedRing.zero_add]
    · intro j' hf
      have hlast : f (Fin.last k) = OrderedRing.zero := by
        apply hf (Fin.last k)
        intro heq
        have hval := congrArg Fin.val heq
        simp only [Fin.val_castSucc, Fin.val_last] at hval
        omega
      have hsub : finSum k (fun i => f i.castSucc) = f j'.castSucc := by
        apply ih j' (fun i => f i.castSucc)
        intro r hr
        exact hf r.castSucc (fun heq => hr (Fin.castSucc_inj.mp heq))
      rw [hsub, hlast, OrderedRing.add_zero]

theorem finSum_add {α : Type} [OrderedRing α] (n : Nat) (f g : Fin n → α) :
    finSum n (fun i => OrderedRing.add (f i) (g i)) =
      OrderedRing.add (finSum n f) (finSum n g) := by
  induction n with
  | zero => exact (OrderedRing.add_zero OrderedRing.zero).symm
  | succ k ih =>
    simp only [finSum]
    rw [ih (fun i => f i.castSucc) (fun i => g i.castSucc)]
    let A := finSum k (fun i => f i.castSucc)
    let B := finSum k (fun i => g i.castSucc)
    let a := f (Fin.last k)
    let b := g (Fin.last k)
    change OrderedRing.add (OrderedRing.add A B) (OrderedRing.add a b) =
      OrderedRing.add (OrderedRing.add A a) (OrderedRing.add B b)
    calc OrderedRing.add (OrderedRing.add A B) (OrderedRing.add a b)
        = OrderedRing.add A (OrderedRing.add B (OrderedRing.add a b)) := OrderedRing.add_assoc _ _ _
      _ = OrderedRing.add A (OrderedRing.add a (OrderedRing.add B b)) := by
            rw [← OrderedRing.add_assoc B a b, OrderedRing.add_comm B a, OrderedRing.add_assoc]
      _ = OrderedRing.add (OrderedRing.add A a) (OrderedRing.add B b) :=
            (OrderedRing.add_assoc _ _ _).symm

theorem finSum_sub {α : Type} [OrderedRing α] (n : Nat) (f g : Fin n → α) :
    finSum n (fun i => OrderedRing.sub (f i) (g i)) =
      OrderedRing.sub (finSum n f) (finSum n g) := by
  induction n with
  | zero => exact (sub_self_eq_zero OrderedRing.zero).symm
  | succ k ih =>
    simp only [finSum]
    rw [ih (fun i => f i.castSucc) (fun i => g i.castSucc)]
    exact (add_sub_add_eq _ _ _ _).symm

theorem finSum_mul_left {α : Type} [OrderedRing α] (n : Nat) (c : α) (f : Fin n → α) :
    finSum n (fun i => OrderedRing.mul c (f i)) = OrderedRing.mul c (finSum n f) := by
  induction n with
  | zero => exact (OrderedRing.mul_zero c).symm
  | succ k ih =>
    simp only [finSum]
    rw [ih (fun i => f i.castSucc), OrderedRing.mul_add]

theorem vecMatMul_zeroMat {α : Type} [OrderedRing α] {m n : Nat} (u : Vec α m) :
    vecMatMul u (zeroMat m n) = zeroVec n := by
  funext c
  unfold vecMatMul zeroMat zeroVec
  apply finSum_all_zero
  intro r
  exact OrderedRing.mul_zero (u r)

theorem vecAdd_zeroVec {α : Type} [OrderedRing α] {n : Nat} (x : Vec α n) :
    vecAdd x (zeroVec n) = x := by
  funext i
  exact OrderedRing.add_zero (x i)

theorem vecScale_zero {α : Type} [OrderedRing α] {n : Nat} (v : Vec α n) :
    vecScale (OrderedRing.zero : α) v = zeroVec n := by
  funext i
  exact OrderedRing.zero_mul (v i)

theorem vecMatMul_rank1 {α : Type} [OrderedRing α] {F D : Nat}
    (h : Vec α F) (j : Fin F) (v : Vec α D) :
    vecMatMul h (rank1Mat j v) = vecScale (h j) v := by
  funext c
  unfold vecMatMul rank1Mat vecScale
  have hsum : finSum F (fun r => OrderedRing.mul (h r) (if r = j then v c else OrderedRing.zero)) =
      OrderedRing.mul (h j) (if j = j then v c else OrderedRing.zero) := by
    apply finSum_single F j
    intro r hr
    simp only [hr, ↓reduceIte]
    exact OrderedRing.mul_zero (h r)
  rw [hsum]
  simp

theorem dot_vecAdd_left {α : Type} [OrderedRing α] {n : Nat} (a b w : Vec α n) :
    dot (vecAdd a b) w = OrderedRing.add (dot a w) (dot b w) := by
  unfold dot vecAdd
  have h : (fun i => OrderedRing.mul (OrderedRing.add (a i) (b i)) (w i)) =
      (fun i => OrderedRing.add (OrderedRing.mul (a i) (w i)) (OrderedRing.mul (b i) (w i))) := by
    funext i
    exact OrderedRing.add_mul (a i) (b i) (w i)
  rw [h]
  exact finSum_add n _ _

theorem dot_vecScale_left {α : Type} [OrderedRing α] {n : Nat} (c : α) (v w : Vec α n) :
    dot (vecScale c v) w = OrderedRing.mul c (dot v w) := by
  unfold dot vecScale
  have h : (fun i => OrderedRing.mul (OrderedRing.mul c (v i)) (w i)) =
      (fun i => OrderedRing.mul c (OrderedRing.mul (v i) (w i))) := by
    funext i
    exact OrderedRing.mul_assoc c (v i) (w i)
  rw [h]
  exact finSum_mul_left n c _

theorem dot_vecSub_right {α : Type} [OrderedRing α] {n : Nat} (v w1 w2 : Vec α n) :
    dot v (vecSub w1 w2) = OrderedRing.sub (dot v w1) (dot v w2) := by
  unfold dot vecSub
  have h : (fun i => OrderedRing.mul (v i) (OrderedRing.sub (w1 i) (w2 i))) =
      (fun i => OrderedRing.sub (OrderedRing.mul (v i) (w1 i)) (OrderedRing.mul (v i) (w2 i))) := by
    funext i
    exact mul_sub_eq (v i) (w1 i) (w2 i)
  rw [h]
  exact finSum_sub n _ _

-- ============================================================================
-- 3. Core Rank-1 Locality, Zero Collateral, Reversibility & Margin Flip Theorems
-- ============================================================================

/-- Zero-attention-delta Layer-8 residual suffix (`W_O = 0`, arbitrary `attn`, `ffn`, `W_D`). -/
def evalHidden {α : Type} [OrderedRing α] {D F : Nat}
    (attn : Vec α D → Vec α D) (ffn : Vec α D → Vec α F)
    (W_D : Mat α F D) (x : Vec α D) : Vec α D :=
  let x' := vecAdd x (vecMatMul (attn x) (zeroMat D D))
  vecAdd x' (vecMatMul (ffn x') W_D)

def evalEdited {α : Type} [OrderedRing α] {D F V : Nat}
    (finalProj : Vec α D → Vec α D → Vec α V)
    (attn : Vec α D → Vec α D) (ffn : Vec α D → Vec α F)
    (W_D : Mat α F D) (γ : Vec α D) (x : Vec α D) : Vec α V :=
  finalProj (evalHidden attn ffn W_D x) γ

def evalParent {α : Type} {D V : Nat}
    (finalProj : Vec α D → Vec α D → Vec α V) (γ : Vec α D) (x : Vec α D) : Vec α V :=
  finalProj x γ

/-- **Theorem 1 (`rank1_residual_delta`):**
    Writing rank-1 row `W_D := e_j v^T` onto the zero-delta substrate (`W_O = 0, W_D_0 = 0`)
    yields exact residual delta `evalHidden(x) = x + h_j(x) · v` for every input `x`. -/
theorem rank1_residual_delta {α : Type} [OrderedRing α] {D F : Nat}
    (attn : Vec α D → Vec α D) (ffn : Vec α D → Vec α F)
    (j : Fin F) (v : Vec α D) (x : Vec α D) :
    evalHidden attn ffn (rank1Mat j v) x = vecAdd x (vecScale (ffn x j) v) := by
  unfold evalHidden
  dsimp only
  rw [vecMatMul_zeroMat, vecAdd_zeroVec, vecMatMul_rank1]

/-- **Theorem 2 (`rank1_zero_collateral`):**
    For EVERY control input `x` where dormant neuron `h_j(x) = ffn x j = 0`,
    both the hidden state AND the full downstream output (through ANY `finalProj`, including
    nonlinear RMSNorm + tied unembedding) are identically equal to the parent model! -/
theorem rank1_zero_collateral {α : Type} [OrderedRing α] {D F V : Nat}
    (finalProj : Vec α D → Vec α D → Vec α V)
    (attn : Vec α D → Vec α D) (ffn : Vec α D → Vec α F)
    (γ_parent : Vec α D) (j : Fin F) (v : Vec α D) (x : Vec α D)
    (hdormant : ffn x j = OrderedRing.zero) :
    evalEdited finalProj attn ffn (rank1Mat j v) γ_parent x =
      evalParent finalProj γ_parent x := by
  unfold evalEdited evalParent
  rw [rank1_residual_delta, hdormant, vecScale_zero, vecAdd_zeroVec]

/-- **Theorem 3a (`rank1_exact_reversibility`):**
    Subtracting `e_j v^T` from `W_D_0 + e_j v^T` restores the exact zero-delta matrix `0`
    and recovers exact parent equivalence on every input `x`. -/
theorem rank1_exact_reversibility {α : Type} [OrderedRing α] {D F V : Nat}
    (finalProj : Vec α D → Vec α D → Vec α V)
    (attn : Vec α D → Vec α D) (ffn : Vec α D → Vec α F)
    (γ_parent : Vec α D) (j : Fin F) (v : Vec α D) :
    matSub (matAdd (zeroMat F D) (rank1Mat j v)) (rank1Mat j v) = zeroMat F D ∧
    (∀ x : Vec α D,
      evalEdited finalProj attn ffn
        (matSub (matAdd (zeroMat F D) (rank1Mat j v)) (rank1Mat j v)) γ_parent x =
      evalParent finalProj γ_parent x) := by
  have hmat : matSub (matAdd (zeroMat F D) (rank1Mat j v)) (rank1Mat j v) = zeroMat F D := by
    funext r c
    unfold matSub matAdd zeroMat
    rw [OrderedRing.zero_add, sub_self_eq_zero]
  refine ⟨hmat, ?_⟩
  intro x
  rw [hmat]
  unfold evalEdited evalParent evalHidden
  dsimp only
  rw [vecMatMul_zeroMat, vecAdd_zeroVec, vecMatMul_zeroMat, vecAdd_zeroVec]

/-- **Theorem 3b (`rank1_zeroRow_reversibility`):**
    Zeroing row `j` in place (the exact byte-overwrite rollback on `merged_rank1_edit.sp`)
    likewise restores `zeroMat F D` identically. -/
theorem rank1_zeroRow_reversibility {α : Type} [OrderedRing α] {F D : Nat}
    (j : Fin F) (v : Vec α D) :
    zeroRow (rank1Mat j v) j = zeroMat F D := by
  funext r c
  unfold zeroRow rank1Mat zeroMat
  by_cases h : r = j
  · simp [h]
  · simp [h]

/-- Exact linear-readout logit margin shift induced by rank-1 edit `e_j v^T`. -/
theorem rank1_margin_shift {α : Type} [OrderedRing α] {D F : Nat}
    (attn : Vec α D → Vec α D) (ffn : Vec α D → Vec α F)
    (j : Fin F) (v w_pos w_neg x : Vec α D) :
    let x_ed := evalHidden attn ffn (rank1Mat j v) x
    OrderedRing.sub (dot x_ed w_pos) (dot x_ed w_neg) =
      OrderedRing.add
        (OrderedRing.sub (dot x w_pos) (dot x w_neg))
        (OrderedRing.mul (ffn x j) (dot v (vecSub w_pos w_neg))) := by
  dsimp only
  rw [rank1_residual_delta, dot_vecAdd_left, dot_vecAdd_left,
      dot_vecScale_left, dot_vecScale_left, add_sub_add_eq,
      ← mul_sub_eq, ← dot_vecSub_right v w_pos w_neg]

/-- **Theorem 4 (`rank1_margin_flip` over any `OrderedField α`):**
    If `h_j(x) > 0` and `⟨v, w_pos - w_neg⟩ > (s_neg - s_pos) / h_j(x)`, then the edited
    logit margin strictly flips to `pos > neg` without modifying the shared foundation
    (`x, w_pos, w_neg` unchanged). -/
theorem rank1_margin_flip {α : Type} [OrderedField α] {D F : Nat}
    (attn : Vec α D → Vec α D) (ffn : Vec α D → Vec α F)
    (j : Fin F) (v w_pos w_neg x : Vec α D)
    (hact : OrderedRing.lt OrderedRing.zero (ffn x j))
    (hmargin : OrderedRing.lt
      (OrderedField.div (OrderedRing.sub (dot x w_neg) (dot x w_pos)) (ffn x j))
      (dot v (vecSub w_pos w_neg))) :
    let x_ed := evalHidden attn ffn (rank1Mat j v) x
    OrderedRing.lt (dot x_ed w_neg) (dot x_ed w_pos) := by
  dsimp only
  rw [OrderedRing.lt_iff_sub_pos]
  rw [rank1_margin_shift]
  have hmul : OrderedRing.lt
      (OrderedRing.mul (ffn x j)
        (OrderedField.div (OrderedRing.sub (dot x w_neg) (dot x w_pos)) (ffn x j)))
      (OrderedRing.mul (ffn x j) (dot v (vecSub w_pos w_neg))) :=
    OrderedRing.mul_lt_mul_of_pos_left (ffn x j) _ _ hact hmargin
  rw [OrderedField.mul_div_cancel_of_pos _ _ hact] at hmul
  have hadd := OrderedRing.add_lt_add_left _ _ (OrderedRing.sub (dot x w_pos) (dot x w_neg)) hmul
  rw [neg_sub_eq] at hadd
  exact hadd

/-- Positive-scale invariance (matching RMSNorm `1 / rms(h'') > 0` shared by `pos` & `neg` logits):
    under any strictly positive normalization scale `κ > 0`, the strict flip `pos > neg` holds. -/
theorem rank1_margin_flip_scaled {α : Type} [OrderedField α] {D F : Nat}
    (attn : Vec α D → Vec α D) (ffn : Vec α D → Vec α F)
    (j : Fin F) (v w_pos w_neg x : Vec α D) (κ : α)
    (hκ : OrderedRing.lt OrderedRing.zero κ)
    (hact : OrderedRing.lt OrderedRing.zero (ffn x j))
    (hmargin : OrderedRing.lt
      (OrderedField.div (OrderedRing.sub (dot x w_neg) (dot x w_pos)) (ffn x j))
      (dot v (vecSub w_pos w_neg))) :
    let x_ed := evalHidden attn ffn (rank1Mat j v) x
    OrderedRing.lt (OrderedRing.mul κ (dot x_ed w_neg)) (OrderedRing.mul κ (dot x_ed w_pos)) :=
  OrderedRing.mul_lt_mul_of_pos_left κ _ _ hκ
    (rank1_margin_flip attn ffn j v w_pos w_neg x hact hmargin)

-- ============================================================================
-- 4. Broken-Model Negative Controls (Concrete Witnesses over `Int` and `Q`)
-- ============================================================================

private def j0 : Fin 1 := ⟨0, Nat.zero_lt_one⟩
private def constVec1 {α : Type} (c : α) : Vec α 1 := fun _ => c

/-- Negative control 1: when `h_j(x) ≠ 0` (`= 2`) and `v ≠ 0` (`= [3]`), collateral drift
    is strictly nonzero (`evalHidden(x) ≠ x`), proving `h_j(x) = 0` is non-vacuous. -/
theorem neg_ctrl_active_neuron_nonzero_collateral :
    let attn : Vec Int 1 → Vec Int 1 := fun _ => constVec1 0
    let ffn  : Vec Int 1 → Vec Int 1 := fun _ => constVec1 2
    let v    : Vec Int 1 := constVec1 3
    let x    : Vec Int 1 := constVec1 10
    evalHidden attn ffn (rank1Mat j0 v) x ≠ x := by
  dsimp only
  intro heq
  have h0 := congrFun heq j0
  simp [evalHidden, rank1Mat, vecAdd, vecMatMul, finSum, zeroMat, constVec1, j0,
        OrderedRing.add, OrderedRing.mul, OrderedRing.zero] at h0

/-- Negative control 2 (over exact rational field `Q`): when `h_j(x) = 2 > 0`,
    `s_pos = 1`, `s_neg = 6` (`(s_neg - s_pos) / h_j = 5/2`), and `⟨v, w_pos - w_neg⟩ = 2 ≤ 5/2`,
    the margin condition fails and the edited logit does NOT flip (`¬ (s_neg' < s_pos')`). -/
theorem neg_ctrl_insufficient_margin_no_flip :
    let attn  : Vec Q 1 → Vec Q 1 := fun _ => constVec1 (Q.ofInt 0)
    let ffn   : Vec Q 1 → Vec Q 1 := fun _ => constVec1 (Q.ofInt 2)
    let x     : Vec Q 1 := constVec1 (Q.ofInt 1)
    let w_pos : Vec Q 1 := constVec1 (Q.ofInt 1)
    let w_neg : Vec Q 1 := constVec1 (Q.ofInt 6)
    let v     : Vec Q 1 := constVec1 (Q.mk (-2) 5 (by omega))
    let x_ed  := evalHidden attn ffn (rank1Mat j0 v) x
    ¬ OrderedRing.lt (dot x_ed w_neg) (dot x_ed w_pos) := by
  -- Note: x = [1], w_pos = [1] -> s_pos = 1; w_neg = [6] -> s_neg = 6.
  -- w_pos - w_neg = [-5], v = [-2/5] -> dot v (w_pos - w_neg) = (-2/5)*(-5) = 2 <= 5/2.
  -- Edited hidden x_ed = [1 + 2*(-2/5)] = [1/5], so s_pos' = 1/5, s_neg' = 6/5 -> s_neg' > s_pos'!
  dsimp only
  rw [rank1_residual_delta]
  dsimp only [constVec1]
  intro hlt
  have hraw : rawLt
      (rawAdd (rawMul (rawAdd ⟨1, 1, by omega⟩ (rawMul ⟨2, 1, by omega⟩ ⟨-2, 5, by omega⟩))
                      ⟨6, 1, by omega⟩) ⟨0, 1, by omega⟩)
      (rawAdd (rawMul (rawAdd ⟨1, 1, by omega⟩ (rawMul ⟨2, 1, by omega⟩ ⟨-2, 5, by omega⟩))
                      ⟨1, 1, by omega⟩) ⟨0, 1, by omega⟩) := by
    have hsimp : dot (vecAdd (constVec1 (Q.ofInt 1)) (vecScale (Q.ofInt 2) (constVec1 (Q.mk (-2) 5 (by omega)))))
                     (constVec1 (Q.ofInt 6)) =
                 Quotient.mk rawQSetoid
                   (rawAdd (rawMul (rawAdd ⟨1, 1, by omega⟩ (rawMul ⟨2, 1, by omega⟩ ⟨-2, 5, by omega⟩))
                                   ⟨6, 1, by omega⟩) ⟨0, 1, by omega⟩) := by
      unfold dot finSum vecAdd vecScale constVec1 Q.ofInt Q.mk
      change OrderedRing.add (OrderedRing.zero : Q) _ = _
      rw [OrderedRing.add_comm]
      rfl
    have hsimp2 : dot (vecAdd (constVec1 (Q.ofInt 1)) (vecScale (Q.ofInt 2) (constVec1 (Q.mk (-2) 5 (by omega)))))
                      (constVec1 (Q.ofInt 1)) =
                  Quotient.mk rawQSetoid
                    (rawAdd (rawMul (rawAdd ⟨1, 1, by omega⟩ (rawMul ⟨2, 1, by omega⟩ ⟨-2, 5, by omega⟩))
                                    ⟨1, 1, by omega⟩) ⟨0, 1, by omega⟩) := by
      unfold dot finSum vecAdd vecScale constVec1 Q.ofInt Q.mk
      change OrderedRing.add (OrderedRing.zero : Q) _ = _
      rw [OrderedRing.add_comm]
      rfl
    change Q.lt _ _ at hlt
    rw [hsimp, hsimp2] at hlt
    exact hlt
  unfold rawLt rawAdd rawMul at hraw
  simp at hraw

/-- Negative control 3 (Step D `-v` control): negating `v` strictly worsens the logit margin
    compared to the parent when `h_j(x) > 0` and `⟨v, w_pos - w_neg⟩ > 0`. -/
theorem neg_ctrl_flipped_sign_worsens_margin :
    let attn  : Vec Int 1 → Vec Int 1 := fun _ => constVec1 0
    let ffn   : Vec Int 1 → Vec Int 1 := fun _ => constVec1 2
    let x     : Vec Int 1 := constVec1 1
    let w_pos : Vec Int 1 := constVec1 3
    let w_neg : Vec Int 1 := constVec1 1
    let v_neg : Vec Int 1 := constVec1 (-3)
    let x_ed  := evalHidden attn ffn (rank1Mat j0 v_neg) x
    OrderedRing.lt (OrderedRing.sub (dot x_ed w_pos) (dot x_ed w_neg))
                   (OrderedRing.sub (dot x w_pos) (dot x w_neg)) := by
  dsimp only
  rw [rank1_margin_shift]
  simp [dot, finSum, vecSub, constVec1,
        OrderedRing.add, OrderedRing.sub, OrderedRing.mul, OrderedRing.zero, OrderedRing.lt]

-- ============================================================================
-- 5. Axiom Audit (#print axioms on every exported theorem)
-- ============================================================================

#print axioms finSum_single
#print axioms vecMatMul_rank1
#print axioms rank1_residual_delta
#print axioms rank1_zero_collateral
#print axioms rank1_exact_reversibility
#print axioms rank1_zeroRow_reversibility
#print axioms rank1_margin_shift
#print axioms rank1_margin_flip
#print axioms rank1_margin_flip_scaled
#print axioms neg_ctrl_active_neuron_nonzero_collateral
#print axioms neg_ctrl_insufficient_margin_no_flip
#print axioms neg_ctrl_flipped_sign_worsens_margin

end OmegaConductor.Rank1Locality
