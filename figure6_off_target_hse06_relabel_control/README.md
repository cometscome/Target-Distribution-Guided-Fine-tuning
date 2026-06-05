Auxiliary source-data bundle for the off-target HSE06 relabeling control
discussed in the Figure 6 / Table 1 NPT analysis.

This bundle follows the workflow described in the manuscript:

1. `mace_pimd_npt_48_foundation_md_600K_1200/`
   - 48-atom foundation-model NPT trajectory at 600 K.
   - This is the off-target sampling pool from which candidate configurations
     were drawn.

2. `hse06_from_mace_npt_48_600/`
   - Selection and HSE06 relabeling stage for 600 configurations.
   - The public copy keeps the selected-structure list plus the aggregated
     outputs used downstream: `hse06_energies.csv` and
     `mace_hse06_finetune.xyz`.
   - Raw per-job VASP outputs and `POTCAR` files are intentionally omitted.

3. `mace_finetune_hse06_from_mace_md_48_600/`
   - Fine-tuning setup and resulting MACE model for the relabeled control.

4. `mace_pimd_npt_48_hse06_npt600labels600_md_300K/`
   - Separate 48-atom NPT production MD at 300 K using the relabeled-control
     model.

These files are included for provenance of the auxiliary control discussed in
the text; the current `source_data/scripts/` regeneration workflow for the
manuscript figures does not depend on this bundle.
