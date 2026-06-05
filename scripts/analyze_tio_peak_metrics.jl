#!/usr/bin/env julia

using Printf
using Statistics

const SCRIPT_DIR = @__DIR__
const SOURCE_DATA = normpath(joinpath(SCRIPT_DIR, ".."))
const FIGURES_DIR = joinpath(SOURCE_DATA, "figures")
mkpath(FIGURES_DIR)

include(joinpath(SCRIPT_DIR, "tio_peak_metrics_common.jl"))

const NVT_BASE = joinpath(SOURCE_DATA, "figure3_nearest_tio")
const NPT_BASE = joinpath(SOURCE_DATA, "figure6_npt_cell")
const TIO_WINDOW = (1.6, 2.2)

const DATASETS = [
    ("Foundation MACE control", "NVT 300 K", NVT_BASE, "mace_pimd_nvt_0"),
    ("PBE-adapted MACE MD", "NVT 300 K", NVT_BASE, "mace_pimd_nvt_48_trainednpt300K_240th"),
    ("r^2SCAN-adapted MACE MD", "NVT 300 K", NVT_BASE, "mace_pimd_nvt_48_r2scan_trainednpt300K_240th"),
    ("HSE06-adapted MACE MD", "NVT 300 K", NVT_BASE, "mace_pimd_nvt_hse06_48_trainednpt300K_240th"),
    ("r^2SCAN SLHMC accepted-state reference", "NVT 300 K", NVT_BASE, "vasp6_slhmc_mace_fixed_r2scan_32length_2"),
    ("HSE06 SLHMC accepted-state reference", "NVT 300 K", NVT_BASE, "vasp6_slhmc_mace_fixed_hse06_32length"),
    ("PBE-adapted MACE MD", "NPT ambient pressure", NPT_BASE, "mace_pimd_npt_48_pbe_trainednpt600K_600th"),
    ("PBE SLHMC NPT reference", "NPT ambient pressure", NPT_BASE, "vasp6_slhmc_mace_npt_fixed_8length"),
    ("HSE06-adapted MACE MD", "NPT ambient pressure", NPT_BASE, "mace_pimd_npt_48_hse06_trainednpt600K_600th"),
    ("HSE06 SLHMC NPT reference", "NPT ambient pressure", NPT_BASE, "vasp6_slhmc_mace_npt_fixed_hse06_4length"),
]

function analyze_dataset(label, ensemble, base_dir, dir)
    frame_distances, _ = pair_distances_by_frame(base_dir, dir, (1, 2))
    peak_r, peak_se = peak_and_se_interpolated(frame_distances, TIO_WINDOW)
    peak_se_legacy = block_bootstrap_peak_se_legacy(frame_distances, TIO_WINDOW)
    frame_coord = frame_coordination_stats(base_dir, dir)
    coord_mean = mean(frame_coord)
    coord_se = block_bootstrap_mean_se(frame_coord)
    return (
        label=label,
        ensemble=ensemble,
        dir=dir,
        peak_r=peak_r,
        peak_se=peak_se,
        peak_se_legacy=peak_se_legacy,
        coord_mean=coord_mean,
        coord_se=coord_se,
    )
end

rows = [analyze_dataset(args...) for args in DATASETS]

outfile = joinpath(FIGURES_DIR, "table1_tio_peak_metrics.csv")
open(outfile, "w") do io
    println(io, "label,ensemble,dir,peak_r_A,peak_r_se_A,peak_r_se_legacy_A,coordination_mean,coordination_se")
    for row in rows
        @printf(io, "%s,%s,%s,%.8f,%.8f,%.8f,%.8f,%.8f\n",
            row.label, row.ensemble, row.dir, row.peak_r, row.peak_se, row.peak_se_legacy, row.coord_mean, row.coord_se)
    end
end

println("Wrote $outfile")
