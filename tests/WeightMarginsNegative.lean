import ProofLinks
import WeightMargins

/- SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
   A shared module alone does not establish a proof dependency. -/
run_cmd checkProofLinks ``WeightMargins.signed17 [``Astra.restore]
example : (0 : Int) % 241 = 241 % 241 → (0 : Int) = 241 := by decide
example : 1 + dotZ [1] [-1] > 0 := by decide
example : ReplayMeasure.losses [(true,false),(false,true)] = 0 := by decide
