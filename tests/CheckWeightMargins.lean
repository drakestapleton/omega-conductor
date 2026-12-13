import ProofLinks
import WeightMargins

/- SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception -/
open OmegaConductor.Rank1Locality
open OmegaRnsFp64OnBf16Hmma
open WeightMargins

run_cmd do
  checkProofLinks ``bank17_pairwise [``fp64_17p_pairwise_coprime_bool]
  checkProofLinks ``signed17
    [``bank17_pairwise, ``crt_signed_unique_list, ``fp64_17p_exceeds_2pow122_and_fits_u128]
  checkProofLinks ``solved_row [``Astra.gap, ``rank1_margin_shift]
  checkProofLinks ``row1178_gap [``solved_row]
  checkProofLinks ``restore_slice [``Astra.restore, ``cpatch_rollback_involution]
  checkProofLinks ``positive_after_cotrig [``cotrig_margin_safe, ``dotZ_ge_neg_cotrig]
  checkProofLinks ``retains_both [``ReplayMeasure.survives]
  checkProofLinks ``neg_ctrl_swap []
  checkProofLinks ``neg_ctrl_insufficient_bank []
  checkProofLinks ``neg_ctrl_equality_ties []
