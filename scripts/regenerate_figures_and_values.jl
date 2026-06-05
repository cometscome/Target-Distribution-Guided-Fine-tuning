#!/usr/bin/env julia

# Public helper: regenerate all figures and manuscript-facing values from the
# self-contained files in source_data.

using Dates
using Printf

const SCRIPT_DIR = @__DIR__
const SOURCE_DATA = normpath(joinpath(SCRIPT_DIR, ".."))
const FIGURES_DIR = joinpath(SOURCE_DATA, "figures")
const TMP_RUN_DIR = joinpath(SOURCE_DATA, "tmp_run")

const PLOT_SCRIPTS = [
    "plot_fig1_concept_distribution_guided.jl",
    "plot_slhmc_rmse.jl",
    "plot_nvt48_nearest_tio_hist.jl",
    "plot_nvt_216_tio_rdf.jl",
    "plot_hse06_npt_rdf_appendix.jl",
    "plot_nvt48_rdf_pairs_vs_slhmc.jl",
    "analyze_tio_peak_metrics.jl",
    "extract_npt_cell_data.jl",
    "make_figures.jl",
]

function parse_csv(path::AbstractString)
    isfile(path) || return Vector{Dict{String,String}}()
    lines = readlines(path)
    isempty(lines) && return Vector{Dict{String,String}}()
    header = split(lines[1], ",")
    rows = Vector{Dict{String,String}}()
    for line in lines[2:end]
        isempty(strip(line)) && continue
        vals = split(line, ",")
        row = Dict{String,String}()
        for (k, v) in zip(header, vals)
            row[k] = v
        end
        push!(rows, row)
    end
    return rows
end

f(row, key) = parse(Float64, row[key])

function latest_by(rows, group_key, step_key)
    grouped = Dict{String,Vector{Dict{String,String}}}()
    for row in rows
        push!(get!(grouped, row[group_key], Dict{String,String}[]), row)
    end
    return Dict(key => sort(vals, by=row -> f(row, step_key))[end] for (key, vals) in grouped)
end

function run_plots()
    mkpath(FIGURES_DIR)
    mkpath(TMP_RUN_DIR)
    for script in PLOT_SCRIPTS
        println("[plot] julia scripts/$script")
        run(Cmd(`julia $(joinpath(SCRIPT_DIR, script))`; dir=TMP_RUN_DIR))
    end
end

function add_nearest!(lines)
    rows = parse_csv(joinpath(SOURCE_DATA, "figure3_nearest_tio", "fig_nvt48_nearest_tio_hist_summary.csv"))
    isempty(rows) && return
    by_label = Dict(row["label"] => row for row in rows)
    push!(lines, "## Figure 3: nearest-neighbor Ti-O distances", "")
    push!(lines, "| label | mean (A) | std (A) | bootstrap SE (A) | W1 to HSE06 ref (A) | W1 to r2SCAN ref (A) | samples |")
    push!(lines, "|---|---:|---:|---:|---:|---:|---:|")
    for row in rows
        push!(lines, @sprintf("| %s | %.4f | %.4f | %.4f | %.4f | %.4f | %s |",
            row["label"], f(row, "mean_A"), f(row, "std_A"), f(row, "mean_se_A"),
            f(row, "w1_to_hse06_ref_A"), f(row, "w1_to_r2scan_ref_A"), row["nsamples"]))
    end
    push!(lines, "")
    required = ["Foundation MD", "PBE MD", "r2SCAN MD", "HSE06 MD", "HSE06 SLHMC", "r2SCAN SLHMC"]
    if all(haskey(by_label, key) for key in required)
        push!(lines, "Suggested text values:")
        push!(lines, @sprintf("- Foundation/PBE/r2SCAN/HSE06 MACE MD means: %.3f, %.3f, %.3f, and %.3f A.",
            f(by_label["Foundation MD"], "mean_A"), f(by_label["PBE MD"], "mean_A"),
            f(by_label["r2SCAN MD"], "mean_A"), f(by_label["HSE06 MD"], "mean_A")))
        push!(lines, @sprintf("- HSE06 MACE MD vs HSE06 SLHMC: %.4f vs %.4f A.",
            f(by_label["HSE06 MD"], "mean_A"), f(by_label["HSE06 SLHMC"], "mean_A")))
        push!(lines, @sprintf("- r2SCAN MACE MD vs r2SCAN SLHMC: %.4f vs %.4f A.",
            f(by_label["r2SCAN MD"], "mean_A"), f(by_label["r2SCAN SLHMC"], "mean_A")))
        push!(lines, @sprintf("- Wasserstein distance to HSE06 reference: foundation %.4f A, HSE06-adapted MD %.4f A.",
            f(by_label["Foundation MD"], "w1_to_hse06_ref_A"), f(by_label["HSE06 MD"], "w1_to_hse06_ref_A")))
        push!(lines, @sprintf("- Wasserstein distance to r2SCAN reference: foundation %.4f A, r2SCAN-adapted MD %.4f A.",
            f(by_label["Foundation MD"], "w1_to_r2scan_ref_A"), f(by_label["r2SCAN MD"], "w1_to_r2scan_ref_A")))
    end
    push!(lines, "")
end

function add_rdf!(lines)
    rows = parse_csv(joinpath(SOURCE_DATA, "figure5_pair_rdf_hse06", "fig_nvt48_rdf_pairs_vs_slhmc_summary.csv"))
    isempty(rows) && return
    push!(lines, "## Figure 5: HSE06 pair-RDF peak positions", "")
    push!(lines, "| pair | dataset | peak r (A) | peak r SE (A) | peak g | coordination | coordination SE |")
    push!(lines, "|---|---|---:|---:|---:|---:|---:|")
    for row in rows
        coord = row["coordination_mean"] == "NaN" ? "—" : @sprintf("%.3f", f(row, "coordination_mean"))
        coord_se = row["coordination_se"] == "NaN" ? "—" : @sprintf("%.3f", f(row, "coordination_se"))
        push!(lines, @sprintf("| %s | %s | %.3f | %.3f | %.3f | %s | %s |", row["pair"], row["dataset"], f(row, "peak_r_A"), f(row, "peak_r_se_A"), f(row, "peak_g"), coord, coord_se))
    end
    push!(lines, "")
    tio = Dict(row["dataset"] => row for row in rows if row["pair"] == "TiO")
    if haskey(tio, "HSE06 SLHMC accepted") && haskey(tio, "HSE06-adapted MACE MD")
        push!(lines, "Suggested text values:")
        push!(lines, @sprintf("- Ti-O first peak: %.3f A in HSE06 SLHMC and %.3f A in HSE06-adapted MACE MD.",
            f(tio["HSE06 SLHMC accepted"], "peak_r_A"), f(tio["HSE06-adapted MACE MD"], "peak_r_A")))
    end
    push!(lines, "")
end

function add_tio_peak_table!(lines)
    rows = parse_csv(joinpath(FIGURES_DIR, "table1_tio_peak_metrics.csv"))
    isempty(rows) && return
    push!(lines, "## Table 1 Ti-O peak metrics", "")
    push!(lines, "| label | ensemble | peak r (A) | peak r SE (A) | legacy peak SE (A) | coordination | coordination SE |")
    push!(lines, "|---|---|---:|---:|---:|---:|---:|")
    for row in rows
        push!(lines, @sprintf("| %s | %s | %.4f | %.4f | %.4f | %.4f | %.4f |",
            row["label"], row["ensemble"], f(row, "peak_r_A"), f(row, "peak_r_se_A"),
            f(row, "peak_r_se_legacy_A"), f(row, "coordination_mean"), f(row, "coordination_se")))
    end
    push!(lines, "")
end

function add_rmse!(lines)
    rows = parse_csv(joinpath(SOURCE_DATA, "figure2_forward_rmse", "slhmc_forward_rmse.csv"))
    isempty(rows) && return
    max_step = 390.0
    push!(lines, "## Figure 2: forward RMSE", "")
    push!(lines, "| functional | first step | first force RMSE (meV/A) | final step | final force RMSE (meV/A) | final energy RMSE (meV/atom) |")
    push!(lines, "|---|---:|---:|---:|---:|---:|")
    for func in sort(unique(row["functional"] for row in rows))
        sub = sort([row for row in rows if row["functional"] == func && f(row, "model_step") <= max_step], by=row -> f(row, "model_step"))
        isempty(sub) && continue
        first, last = sub[1], sub[end]
        push!(lines, @sprintf("| %s | %d | %.1f | %d | %.1f | %.2f |",
            func, round(Int, f(first, "model_step")), f(first, "rmse_f_mev_A"),
            round(Int, f(last, "model_step")), f(last, "rmse_f_mev_A"), f(last, "rmse_e_mev_atom")))
    end
    push!(lines, "")
end

function add_cell!(lines)
    rows = parse_csv(joinpath(SOURCE_DATA, "figure6_npt_cell", "npt_cell_vs_step.csv"))
    targets = parse_csv(joinpath(SOURCE_DATA, "figure6_npt_cell", "npt_cell_slhmc_targets.csv"))
    (isempty(rows) || isempty(targets)) && return
    latest = latest_by(rows, "series", "slhmc_step")
    target_by = Dict(row["series"] => row for row in targets)
    push!(lines, "## Figure 6: NPT cell values", "")
    push!(lines, "| series | step | a (A) | a SE | b (A) | b SE | c (A) | c SE | V/f.u. (A^3) | V/f.u. SE |")
    push!(lines, "|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|")
    for key in sort(collect(keys(latest)))
        row = latest[key]
        push!(lines, @sprintf("| %s | %d | %.3f | %.3f | %.3f | %.3f | %.3f | %.3f | %.3f | %.3f |",
            key, round(Int, f(row, "slhmc_step")), f(row, "avg_a"), f(row, "avg_a_se"), f(row, "avg_b"), f(row, "avg_b_se"),
            f(row, "avg_c"), f(row, "avg_c_se"), f(row, "avg_volume_per_formula"), f(row, "avg_volume_per_formula_se")))
    end
    for key in sort(collect(keys(target_by)))
        row = target_by[key]
        push!(lines, @sprintf("| %s target | %d | %.3f | %.3f | %.3f | %.3f | %.3f | %.3f | %.3f | %.3f |",
            key, round(Int, f(row, "sim_step")), f(row, "target_a"), f(row, "target_a_se"), f(row, "target_b"), f(row, "target_b_se"),
            f(row, "target_c"), f(row, "target_c_se"), f(row, "target_volume_per_formula"), f(row, "target_volume_per_formula_se")))
    end
    push!(lines, "")
end

function add_acceptance!(lines)
    rows = parse_csv(joinpath(SOURCE_DATA, "slhmc_acceptance_stats.csv"))
    isempty(rows) && return
    push!(lines, "## SLHMC acceptance statistics", "")
    push!(lines, "| ensemble | functional | final cycle | final moves | cumulative acceptance |")
    push!(lines, "|---|---|---:|---:|---:|")
    for row in rows
        push!(lines, @sprintf("| %s | %s | %s | %s | %.3f |",
            row["ensemble"], row["functional"], row["final_cycle"], row["final_moves"],
            f(row, "cumulative_acceptance")))
    end
    push!(lines, "")
end

function write_values_report()
    mkpath(FIGURES_DIR)
    lines = String[]
    push!(lines, "# Manuscript Values", "")
    push!(lines, "Generated: $(Dates.format(now(), "yyyy-mm-dd HH:MM:SS"))", "")
    add_nearest!(lines)
    add_rdf!(lines)
    add_tio_peak_table!(lines)
    add_rmse!(lines)
    add_cell!(lines)
    add_acceptance!(lines)
    report = joinpath(FIGURES_DIR, "manuscript_values.md")
    write(report, join(lines, "\n") * "\n")
    println("[report] $report")
    println()
    println(read(report, String))
end

function main()
    run_plots()
    tmp_gr = joinpath(TMP_RUN_DIR, "gr-temp")
    isdir(tmp_gr) && rm(tmp_gr; recursive=true, force=true)
    write_values_report()
    isdir(TMP_RUN_DIR) && rm(TMP_RUN_DIR; recursive=true, force=true)
end

main()
