#!/usr/bin/env julia

using LinearAlgebra
using Printf

const SCRIPT_DIR = @__DIR__
const SOURCE_DATA = normpath(joinpath(SCRIPT_DIR, ".."))
const DATADIR = joinpath(SOURCE_DATA, "figure6_npt_cell")
const BOHR_TO_ANGSTROM = 0.529177210903
const TARGET_FORMULA_UNITS = 16

function read_average_cell(path)
    lines = readlines(path)
    n = length(lines)
    for start in reverse(1:(n - 4))
        step_cols = split(lines[start])
        volume_cols = split(lines[start + 1])
        h_cols = [split(lines[start + i]) for i in 2:4]
        if length(step_cols) == 1 && length(volume_cols) == 1 && all(length(cols) == 3 for cols in h_cols)
            try
                sim_step = parse(Float64, step_cols[1])
                volume = parse(Float64, volume_cols[1])
                h = zeros(3, 3)
                for i in 1:3
                    h[i, :] .= parse.(Float64, h_cols[i])
                end
                return sim_step, volume, h
            catch
            end
        end
    end
    error("Could not find final average-cell block in $path")
end

function read_box_stats(path)
    lines = readlines(path)
    length(lines) >= 6 || error("Expected six lines in $path")
    mean_h = zeros(3, 3)
    cov_h = zeros(3, 3)
    sim_step = 0.0
    for i in 1:3
        cols = split(lines[i])
        sim_step = parse(Float64, cols[1])
        mean_h[i, :] .= parse.(Float64, cols[2:4])
    end
    for i in 1:3
        cols = split(lines[3 + i])
        cov_h[i, :] .= parse.(Float64, cols[2:4])
    end
    return sim_step, mean_h, cov_h
end

function cell_metrics(h)
    a = norm(h[1, :])
    b = norm(h[2, :])
    c = norm(h[3, :])
    volume = abs(det(h))
    return a, b, c, volume
end

function cell_metric_uncertainties(h, cov_h)
    a = norm(h[1, :])
    b = norm(h[2, :])
    c = norm(h[3, :])
    volume = abs(det(h))
    a_se = sqrt(abs(cov_h[1, 1]))
    b_se = sqrt(abs(cov_h[2, 2]))
    c_se = sqrt(abs(cov_h[3, 3]))
    # First-order propagation for diagonal cells.
    volume_rel_var = 0.0
    a > 0 && (volume_rel_var += abs(cov_h[1, 1]) / a^2)
    b > 0 && (volume_rel_var += abs(cov_h[2, 2]) / b^2)
    c > 0 && (volume_rel_var += abs(cov_h[3, 3]) / c^2)
    volume_se = volume * sqrt(volume_rel_var)
    return a_se, b_se, c_se, volume_se
end

function formula_units_from_poscar(path)
    counts = parse.(Int, split(readlines(path)[7]))
    return sum(counts) ÷ 3
end

function collect_series(
    label,
    pattern;
    include_foundation=false,
    source_supercell=(3, 3, 4),
    target_supercell=(2, 2, 2),
    target_formula_units=TARGET_FORMULA_UNITS,
)
    entries = Tuple{Int,String}[]

    if include_foundation
        dir = joinpath(DATADIR, "mace_pimd_npt_0")
        isdir(dir) && push!(entries, (0, dir))
    end

    for name in readdir(DATADIR)
        m = match(pattern, name)
        m === nothing && continue
        dir = joinpath(DATADIR, name)
        isdir(dir) || continue
        isfile(joinpath(dir, "POSCAR")) || continue
        isfile(joinpath(dir, "averages.ini")) || continue
        push!(entries, (parse(Int, m.captures[1]), dir))
    end

    sort!(entries, by=first)

    rows = NamedTuple[]
    sx, sy, sz = source_supercell
    tx, ty, tz = target_supercell

    for (step, dir) in entries
        source_formula_units = formula_units_from_poscar(joinpath(dir, "POSCAR"))
        sim_step, avg_volume_bohr3, avg_h_bohr = read_average_cell(joinpath(dir, "averages.ini"))
        _, _, cov_h_bohr = read_box_stats(joinpath(dir, "box.ini"))
        avg_h = BOHR_TO_ANGSTROM .* avg_h_bohr
        cov_h = (BOHR_TO_ANGSTROM^2) .* cov_h_bohr
        avg_a_raw, avg_b_raw, avg_c_raw, _ = cell_metrics(avg_h)
        avg_a_se_raw, avg_b_se_raw, avg_c_se_raw, avg_v_se = cell_metric_uncertainties(avg_h, cov_h)
        avg_v_per_fu = avg_volume_bohr3 * BOHR_TO_ANGSTROM^3 / source_formula_units
        avg_v_per_fu_se = avg_v_se / source_formula_units
        all(isfinite, (avg_a_raw, avg_b_raw, avg_c_raw, avg_v_per_fu)) || continue
        push!(
            rows,
            (
                label=label,
                step=step,
                sim_step=sim_step,
                formula_units=target_formula_units,
                avg_a=avg_a_raw / sx * tx,
                avg_b=avg_b_raw / sy * ty,
                avg_c=avg_c_raw / sz * tz,
                avg_a_se=avg_a_se_raw / sx * tx,
                avg_b_se=avg_b_se_raw / sy * ty,
                avg_c_se=avg_c_se_raw / sz * tz,
                avg_v=avg_v_per_fu * target_formula_units,
                avg_v_per_fu=avg_v_per_fu,
                avg_v_se=avg_v_per_fu_se * target_formula_units,
                avg_v_per_fu_se=avg_v_per_fu_se,
            ),
        )
    end

    return rows
end

function collect_single_dir(
    label,
    dir;
    step=0,
    source_supercell=(3, 3, 4),
    target_supercell=(2, 2, 2),
    target_formula_units=TARGET_FORMULA_UNITS,
)
    source_formula_units = formula_units_from_poscar(joinpath(dir, "POSCAR"))
    sim_step, avg_volume_bohr3, avg_h_bohr = read_average_cell(joinpath(dir, "averages.ini"))
    _, _, cov_h_bohr = read_box_stats(joinpath(dir, "box.ini"))
    avg_h = BOHR_TO_ANGSTROM .* avg_h_bohr
    cov_h = (BOHR_TO_ANGSTROM^2) .* cov_h_bohr
    avg_a_raw, avg_b_raw, avg_c_raw, _ = cell_metrics(avg_h)
    avg_a_se_raw, avg_b_se_raw, avg_c_se_raw, avg_v_se = cell_metric_uncertainties(avg_h, cov_h)
    avg_v_per_fu = avg_volume_bohr3 * BOHR_TO_ANGSTROM^3 / source_formula_units
    avg_v_per_fu_se = avg_v_se / source_formula_units
    sx, sy, sz = source_supercell
    tx, ty, tz = target_supercell
    return (
        label=label,
        step=step,
        sim_step=sim_step,
        formula_units=target_formula_units,
        avg_a=avg_a_raw / sx * tx,
        avg_b=avg_b_raw / sy * ty,
        avg_c=avg_c_raw / sz * tz,
        avg_a_se=avg_a_se_raw / sx * tx,
        avg_b_se=avg_b_se_raw / sy * ty,
        avg_c_se=avg_c_se_raw / sz * tz,
        avg_v=avg_v_per_fu * target_formula_units,
        avg_v_per_fu=avg_v_per_fu,
        avg_v_se=avg_v_per_fu_se * target_formula_units,
        avg_v_per_fu_se=avg_v_per_fu_se,
    )
end

function slhmc_target(
    label,
    dir;
    slhmc_supercell=(2, 2, 2),
    target_supercell=(2, 2, 2),
    target_formula_units=TARGET_FORMULA_UNITS,
)
    sim_step, volume_bohr3, h_bohr = read_average_cell(joinpath(dir, "averages.ini"))
    _, _, cov_h_bohr = read_box_stats(joinpath(dir, "box.ini"))
    h = BOHR_TO_ANGSTROM .* h_bohr
    cov_h = (BOHR_TO_ANGSTROM^2) .* cov_h_bohr
    a, b, c, _ = cell_metrics(h)
    a_se, b_se, c_se, volume_se = cell_metric_uncertainties(h, cov_h)
    sx, sy, sz = slhmc_supercell
    tx, ty, tz = target_supercell
    formula_units = formula_units_from_poscar(joinpath(dir, "POSCAR"))
    volume = volume_bohr3 * BOHR_TO_ANGSTROM^3
    return (
        label=label,
        sim_step=sim_step,
        a=a / sx * tx,
        b=b / sy * ty,
        c=c / sz * tz,
        a_se=a_se / sx * tx,
        b_se=b_se / sy * ty,
        c_se=c_se / sz * tz,
        volume=volume / formula_units * target_formula_units,
        volume_per_formula=volume / formula_units,
        volume_se=volume_se / formula_units * target_formula_units,
        volume_per_formula_se=volume_se / formula_units,
    )
end

pbe_foundation = collect_single_dir(
    "PBE-trained MACE",
    joinpath(DATADIR, "mace_pimd_npt_0");
    step=0,
    source_supercell=(3, 3, 4),
    target_supercell=(2, 2, 2),
)
pbe_rows = collect_series(
    "PBE-trained MACE",
    r"^mace_pimd_npt_48_pbe_trainednpt600K_([0-9]+)th$";
    source_supercell=(2, 2, 2),
    target_supercell=(2, 2, 2),
)
hse06_rows = collect_series(
    "HSE06-trained MACE",
    r"^mace_pimd_npt_48_hse06_trainednpt600K_([0-9]+)th$";
    source_supercell=(2, 2, 2),
    target_supercell=(2, 2, 2),
)
all_rows = vcat([pbe_foundation], pbe_rows, hse06_rows)

targets = [
    slhmc_target("PBE SLHMC", joinpath(DATADIR, "vasp6_slhmc_mace_npt_fixed_8length")),
    slhmc_target("HSE06 SLHMC", joinpath(DATADIR, "vasp6_slhmc_mace_npt_fixed_hse06_4length")),
]

csv_path = joinpath(DATADIR, "npt_cell_vs_step.csv")
open(csv_path, "w") do io
    println(io, "series,slhmc_step,sim_step,formula_units,avg_a,avg_b,avg_c,avg_a_se,avg_b_se,avg_c_se,avg_volume,avg_volume_per_formula,avg_volume_se,avg_volume_per_formula_se")
    for row in all_rows
        @printf(
            io,
            "%s,%d,%.0f,%d,%.8f,%.8f,%.8f,%.8f,%.8f,%.8f,%.8f,%.8f,%.8f,%.8f\n",
            row.label,
            row.step,
            row.sim_step,
            row.formula_units,
            row.avg_a,
            row.avg_b,
            row.avg_c,
            row.avg_a_se,
            row.avg_b_se,
            row.avg_c_se,
            row.avg_v,
            row.avg_v_per_fu,
            row.avg_v_se,
            row.avg_v_per_fu_se,
        )
    end
end

target_csv_path = joinpath(DATADIR, "npt_cell_slhmc_targets.csv")
open(target_csv_path, "w") do io
    println(io, "series,sim_step,target_a,target_b,target_c,target_a_se,target_b_se,target_c_se,target_volume,target_volume_per_formula,target_volume_se,target_volume_per_formula_se")
    for row in targets
        @printf(
            io,
            "%s,%.0f,%.8f,%.8f,%.8f,%.8f,%.8f,%.8f,%.8f,%.8f,%.8f,%.8f\n",
            row.label,
            row.sim_step,
            row.a,
            row.b,
            row.c,
            row.a_se,
            row.b_se,
            row.c_se,
            row.volume,
            row.volume_per_formula,
            row.volume_se,
            row.volume_per_formula_se,
        )
    end
end

println("Wrote $csv_path")
println("Wrote $target_csv_path")
