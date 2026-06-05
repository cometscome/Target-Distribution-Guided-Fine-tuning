Source data for the paper entitled "Target-Distribution-Guided Cross-Functional Fine-Tuning of Machine-Learning Interatomic Potentials".

The numerical files in this directory are intended to be self-contained for
regenerating the manuscript figures from `source_data_github/scripts/`.
Generated figure outputs are written to `source_data_github/figures/`. Summary
CSV files are written back into the corresponding source-data subdirectories
where applicable.

Figure 1 is a schematic concept figure and has no numerical source data.

Figure 2: forward RMSE during SLHMC fine-tuning
- Data: `figure2_forward_rmse/slhmc_forward_rmse.csv`
- Plot script: `scripts/plot_slhmc_rmse.jl`

Figure 3: nearest-neighbor Ti-O distributions
- Data: `figure3_nearest_tio/*/POSCAR`, `figure3_nearest_tio/*/trj.out`
- Summary: `figure3_nearest_tio/fig_nvt48_nearest_tio_hist_summary.csv`
- Script: `scripts/plot_nvt48_nearest_tio_hist.jl`

Figure 4: Ti-O RDF evolution during fine-tuning
- Data: `figure4_tio_rdf_evolution/*/rdf_TiO.out`
- Script: `scripts/plot_nvt_216_tio_rdf.jl`
- Main figure: `figures/fig_nvt216_tio_rdf_hse06_main.pdf`
- Appendix figure: `figures/fig_nvt216_tio_rdf_pbe_r2scan_appendix.pdf`
- Legacy combined figure: `figures/fig_nvt216_tio_rdf_combined.pdf`

Figure 5: pair RDF comparison for the HSE06-fine-tuned model
- Data: `figure5_pair_rdf_hse06/*/POSCAR`, `figure5_pair_rdf_hse06/*/trj.out`, `figure5_pair_rdf_hse06/*/rdf_TiTi.out`, `rdf_OO.out`, and `rdf_TiO.out`
- Summary: `figure5_pair_rdf_hse06/fig_nvt48_rdf_pairs_vs_slhmc_summary.csv`
- Script: `scripts/plot_nvt48_rdf_pairs_vs_slhmc.jl`

Figure 6: NPT cell parameters and volume
- Data: `figure6_npt_cell/*/POSCAR`, `figure6_npt_cell/*/averages.ini`, `figure6_npt_cell/*/box.ini`
- Derived tables: `figure6_npt_cell/npt_cell_vs_step.csv`, `figure6_npt_cell/npt_cell_slhmc_targets.csv`
- Script: `scripts/make_figures.jl`
- Raw-data extraction script: `scripts/extract_npt_cell_data.jl`
  - Includes only the currently plotted PBE and HSE06 48-atom NPT series, together with the corresponding 48-atom SLHMC targets.
  - The foundation-model control is taken from `mace_pimd_npt_0` and converted to the common 48-atom rutile-cell convention used in the figure.
  - The manuscript PDF is written to `figures/fig_npt_cell_vs_step.pdf`.

Figure 6 / Table 1 auxiliary off-target relabeling control
- Data bundle: `figure6_off_target_hse06_relabel_control/`
- Included stages:
  - `mace_pimd_npt_48_foundation_md_600K_1200/`: the 48-atom foundation-model NPT trajectory at 600 K used as the off-target sampling pool
  - `hse06_from_mace_npt_48_600/`: the HSE06 relabeling stage, including `vasp_jobs/selected_structures.csv`, `hse06_energies.csv`, and `mace_hse06_finetune.xyz`
  - `mace_finetune_hse06_from_mace_md_48_600/`: the fine-tuning setup and resulting `TiO2.model`
  - `mace_pimd_npt_48_hse06_npt600labels600_md_300K/`: the separate 300 K NPT evaluation run for the relabeled control
- Public-copy note:
  - The public bundle intentionally omits raw per-job VASP outputs and `POTCAR` files. The retained CSV/XYZ files are the relabeling products used for the subsequent fine-tuning stage.

Appendix figure: HMC proposal adaptation and acceptance histories
- Data: `hmc_logs/*/hmc.out`
- Script: `scripts/make_figures.jl`
- The manuscript PDF is written to `figures/fig_hmc_acceptance_moves.pdf`.

Regeneration commands for manuscript figures:
- `julia scripts/regenerate_figures_and_values.jl`
  - Regenerates all manuscript figures from the self-contained files in this
    directory and writes `figures/manuscript_values.md` with commonly cited
    values.
- `julia scripts/plot_slhmc_rmse.jl`
- `julia scripts/plot_nvt48_nearest_tio_hist.jl`
- `julia scripts/plot_nvt_216_tio_rdf.jl`
- `julia scripts/plot_nvt48_rdf_pairs_vs_slhmc.jl`
- `julia scripts/extract_npt_cell_data.jl`
- `julia scripts/make_figures.jl`

Expected figure outputs:
- `figures/fig1_concept_distribution_matched_finetuning.pdf`
- `figures/slhmc_forward_rmse.pdf`
- `figures/fig_nvt48_nearest_tio_hist.pdf`
- `figures/fig_nvt216_tio_rdf_hse06_main.pdf`
- `figures/fig_nvt216_tio_rdf_pbe_r2scan_appendix.pdf`
- `figures/fig_nvt216_tio_rdf_combined.pdf`
- `figures/fig_hse06_npt_rdf_appendix.pdf`
- `figures/fig_nvt48_rdf_pairs_vs_slhmc.pdf`
- `figures/fig_npt_cell_vs_step.pdf`
- `figures/fig_hmc_acceptance_moves.pdf`
