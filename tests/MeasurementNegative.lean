import Std
-- Intentionally false controls. The test must see three separate refusals.
example : ([32,109] : List Nat) = [32,109,117,108] := by decide
example : (7 : Nat) + 2 = 8 + 2 := by decide
example : 48 + 8 * (1180416 + 1178 * 384) = 13062193 := by decide
