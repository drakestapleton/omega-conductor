import Lean

/- SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
   Test oracle. Inspect the kernel term of each imported theorem, separately
   from the numerical code. A module import or a matching name is insufficient. -/
open Lean Elab Command

def checkProofLinks (consumer : Name) (providers : List Name) : CommandElabM Unit := do
  let some (.thmInfo decl) := (← getEnv).find? consumer
    | throwError "missing theorem {consumer}"
  for ax in (← collectAxioms consumer) do
    unless [``propext, ``Classical.choice, ``Quot.sound].contains ax do
      throwError "unapproved axiom in {consumer}: {ax}"
  let used := decl.value.getUsedConstants
  for provider in providers do
    let some (.thmInfo _) := (← getEnv).find? provider
      | throwError "missing provider {provider}"
    unless used.contains provider do
      throwError "no direct dependency from {consumer} to {provider}"
    logInfo m!"DIRECT {consumer} <- {provider}"
