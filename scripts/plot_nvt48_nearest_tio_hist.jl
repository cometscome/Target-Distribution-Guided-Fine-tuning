using LinearAlgebra
using Printf
using Plots
using Random
using Statistics

const BOHR_TO_ANGSTROM = 0.529177210903
const ANGSTROM_TO_BOHR = 1.0 / BOHR_TO_ANGSTROM

repo = normpath(joinpath(@__DIR__, ".."))
outdir = normpath(joinpath(@__DIR__, "..", "figures"))
mkpath(outdir)

default(
    fontfamily="Helvetica",
    linewidth=2.6,
    framestyle=:box,
    grid=false,
    dpi=300,
    size=(760, 560),
    guidefontsize=17,
    tickfontsize=14,
    legendfontsize=11,
    titlefontsize=16,
    background_color=:white,
    foreground_color=:black,
    foreground_color_legend=nothing,
    background_color_legend=:white,
)

const OI_BLUE = RGB(0 / 255, 114 / 255, 178 / 255)
const OI_ORANGE = RGB(230 / 255, 159 / 255, 0 / 255)
const OI_PURPLE = RGB(204 / 255, 121 / 255, 167 / 255)
const HSE06_DARK = RGB(128 / 255, 55 / 255, 105 / 255)
const R2SCAN_DARK = RGB(166 / 255, 112 / 255, 0 / 255)

const DATASETS = [
    (
        label="Foundation MACE MD",
        dir="figure3_nearest_tio/mace_pimd_nvt_0",
        color=:gray20,
        linestyle=:dot,
        linewidth=3.8,
        marker=:diamond,
    ),
    (
        label="PBE-adapted MACE MD",
        dir="figure3_nearest_tio/mace_pimd_nvt_48_trainednpt300K_240th",
        color=OI_BLUE,
        linestyle=:solid,
        linewidth=2.3,
        marker=:circle,
    ),
    (
        label="r2SCAN-adapted MACE MD",
        dir="figure3_nearest_tio/mace_pimd_nvt_48_r2scan_trainednpt300K_240th",
        color=OI_ORANGE,
        linestyle=:solid,
        linewidth=2.3,
        marker=:utriangle,
    ),
    (
        label="HSE06-adapted MACE MD",
        dir="figure3_nearest_tio/mace_pimd_nvt_hse06_48_trainednpt300K_240th",
        color=OI_PURPLE,
        linestyle=:solid,
        linewidth=2.3,
        marker=:rect,
    ),
    (
        label="HSE06 SLHMC accepted",
        dir="figure3_nearest_tio/vasp6_slhmc_mace_fixed_hse06_32length",
        color=HSE06_DARK,
        linestyle=:solid,
        linewidth=0.0,
        marker=:star5,
    ),
    (
        label="r2SCAN SLHMC accepted",
        dir="figure3_nearest_tio/vasp6_slhmc_mace_fixed_r2scan_32length_2",
        color=R2SCAN_DARK,
        linestyle=:solid,
        linewidth=0.0,
        marker=:xcross,
    ),
]

is_slhmc(dataset) = occursin("SLHMC", dataset.label)

function read_poscar_cell_counts(path)
    lines = readlines(path)
    scale = parse(Float64, split(lines[2])[1])
    cell_a = zeros(3, 3)
    for i in 1:3
        cell_a[i, :] .= parse.(Float64, split(lines[2 + i])) .* scale
    end
    counts = parse.(Int, split(lines[7]))
    return cell_a, counts
end

function read_frames(path, natoms)
    frames = Vector{Matrix{Float64}}()
    current_step = nothing
    coords = Matrix{Float64}(undef, 0, 3)

    open(path, "r") do io
        for line in eachline(io)
            cols = split(line)
            length(cols) >= 4 || continue
            step = tryparse(Int, cols[1])
            step === nothing && continue
            xyz = tryparse.(Float64, cols[2:4])
            any(x -> x === nothing, xyz) && continue

            if current_step !== nothing && step != current_step
                size(coords, 1) == natoms && push!(frames, coords)
                coords = Matrix{Float64}(undef, 0, 3)
            end

            current_step = step
            coords = vcat(coords, reshape(Float64.(xyz), 1, 3))
        end
    end

    size(coords, 1) == natoms && push!(frames, coords)
    return frames
end

function min_image_delta(delta, cell_lengths_bohr)
    out = copy(delta)
    for k in 1:3
        out[k] -= round(out[k] / cell_lengths_bohr[k]) * cell_lengths_bohr[k]
    end
    return out
end

function nearest_tio_distances(dir)
    cell_a, counts = read_poscar_cell_counts(joinpath(dir, "POSCAR"))
    natoms = sum(counts)
    nti = counts[1]
    no = counts[2]
    cell_lengths_bohr = [norm(cell_a[i, :]) * ANGSTROM_TO_BOHR for i in 1:3]
    frames = read_frames(joinpath(dir, "trj.out"), natoms)

    ti_idx = 1:nti
    o_idx = (nti + 1):(nti + no)
    nearest = Float64[]

    for frame in frames
        for ti in ti_idx
            dmin = Inf
            for o in o_idx
                delta = frame[o, :] .- frame[ti, :]
                delta = min_image_delta(delta, cell_lengths_bohr)
                dmin = min(dmin, norm(delta) * BOHR_TO_ANGSTROM)
            end
            isfinite(dmin) && push!(nearest, dmin)
        end
    end
    return nearest, natoms, length(frames)
end

function nearest_tio_frame_means(dir)
    cell_a, counts = read_poscar_cell_counts(joinpath(dir, "POSCAR"))
    natoms = sum(counts)
    nti = counts[1]
    no = counts[2]
    cell_lengths_bohr = [norm(cell_a[i, :]) * ANGSTROM_TO_BOHR for i in 1:3]
    frames = read_frames(joinpath(dir, "trj.out"), natoms)

    ti_idx = 1:nti
    o_idx = (nti + 1):(nti + no)
    frame_means = Float64[]

    for frame in frames
        per_ti = Float64[]
        for ti in ti_idx
            dmin = Inf
            for o in o_idx
                delta = frame[o, :] .- frame[ti, :]
                delta = min_image_delta(delta, cell_lengths_bohr)
                dmin = min(dmin, norm(delta) * BOHR_TO_ANGSTROM)
            end
            isfinite(dmin) && push!(per_ti, dmin)
        end
        isempty(per_ti) || push!(frame_means, mean(per_ti))
    end
    return frame_means
end

function block_bootstrap_mean_se(values; block_size=10, nboot=400, seed=20260511)
    n = length(values)
    n == 0 && return NaN
    nblocks = max(1, cld(n, block_size))
    rng = MersenneTwister(seed)
    means = Float64[]
    for _ in 1:nboot
        sampled = Float64[]
        sizehint!(sampled, nblocks * block_size)
        for _ in 1:nblocks
            start = rand(rng, 1:n)
            for j in 0:(block_size - 1)
                idx = ((start - 1 + j) % n) + 1
                push!(sampled, values[idx])
            end
        end
        push!(means, mean(sampled))
    end
    return std(means)
end

function wasserstein_1d(x::Vector{Float64}, y::Vector{Float64})
    isempty(x) && return NaN
    isempty(y) && return NaN
    xs = sort(x)
    ys = sort(y)
    n = length(xs)
    m = length(ys)
    i = 1
    j = 1
    cdfx = 0.0
    cdfy = 0.0
    prev = min(xs[1], ys[1])
    area = 0.0
    while i <= n || j <= m
        nextx = i <= n ? xs[i] : Inf
        nexty = j <= m ? ys[j] : Inf
        xnext = min(nextx, nexty)
        area += abs(cdfx - cdfy) * (xnext - prev)
        while i <= n && xs[i] == xnext
            cdfx += 1 / n
            i += 1
        end
        while j <= m && ys[j] == xnext
            cdfy += 1 / m
            j += 1
        end
        prev = xnext
    end
    return area
end

function histogram_density(values, edges)
    counts = zeros(length(edges) - 1)
    for x in values
        x < first(edges) && continue
        x >= last(edges) && continue
        idx = searchsortedlast(edges, x)
        1 <= idx <= length(counts) && (counts[idx] += 1)
    end
    widths = diff(edges)
    total = sum(counts)
    density = total > 0 ? counts ./ (total .* widths) : counts
    centers = [(edges[i] + edges[i + 1]) / 2 for i in 1:(length(edges) - 1)]
    return centers, density
end

edges = collect(1.65:0.005:2.05)

p = plot(
    xlabel="minimum Ti-O distance (Å)",
    ylabel="probability density (1/Å)",
    xlim=(1.68, 1.98),
    ylim=(0, 13.5),
    legend=:topleft,
    left_margin=7Plots.mm,
    bottom_margin=6Plots.mm,
    right_margin=3Plots.mm,
    top_margin=2Plots.mm,
)

results = Dict{String,NamedTuple}()
for dataset in DATASETS
    dir = joinpath(repo, dataset.dir)
    isfile(joinpath(dir, "trj.out")) || error("Missing trj.out in $dir")
    values, natoms, nframes = nearest_tio_distances(dir)
    frame_means = nearest_tio_frame_means(dir)
    centers, density = histogram_density(values, edges)
    if is_slhmc(dataset)
        scatter!(
            p,
            centers,
            density;
            label=dataset.label,
            color=dataset.color,
            marker=dataset.marker,
            markersize=5.8,
            markeralpha=0.9,
            markerstrokecolor=dataset.color,
            markerstrokewidth=1.5,
            markerevery=5,
        )
    else
        plot!(
            p,
            centers,
            density;
            label=dataset.label,
            color=dataset.color,
            linestyle=dataset.linestyle,
            linewidth=dataset.linewidth,
            marker=dataset.marker,
            markersize=3.1,
            markeralpha=0.9,
            markerstrokewidth=0.0,
            markerevery=10,
        )
    end
    meanv = sum(values) / length(values)
    stdv = sqrt(sum((values .- meanv).^2) / (length(values) - 1))
    mean_se = block_bootstrap_mean_se(frame_means)
    results[dataset.label] = (
        dir=dataset.dir,
        natoms=natoms,
        nframes=nframes,
        nsamples=length(values),
        mean_A=meanv,
        std_A=stdv,
        mean_se_A=mean_se,
        values=values,
    )
end

hse06_ref = results["HSE06 SLHMC accepted"].values
r2scan_ref = results["r2SCAN SLHMC accepted"].values

summary_path = joinpath(repo, "figure3_nearest_tio", "fig_nvt48_nearest_tio_hist_summary.csv")
open(summary_path, "w") do io
    println(io, "label,dir,natoms,nframes,nsamples,mean_A,std_A,mean_se_A,w1_to_hse06_ref_A,w1_to_r2scan_ref_A")
    for dataset in DATASETS
        row = results[dataset.label]
        w1_hse06 = wasserstein_1d(row.values, hse06_ref)
        w1_r2scan = wasserstein_1d(row.values, r2scan_ref)
        @printf(io, "%s,%s,%d,%d,%d,%.8f,%.8f,%.8f,%.8f,%.8f\n",
            dataset.label, row.dir, row.natoms, row.nframes, row.nsamples,
            row.mean_A, row.std_A, row.mean_se_A, w1_hse06, w1_r2scan)
    end
end

outfile = joinpath(outdir, "fig_nvt48_nearest_tio_hist.pdf")
savefig(p, outfile)
println("Wrote $outfile")
println("Wrote $summary_path")
