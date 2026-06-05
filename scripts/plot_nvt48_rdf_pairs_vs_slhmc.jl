using Printf
using Plots
using Statistics

repo = normpath(joinpath(@__DIR__, ".."))
datadir = joinpath(repo, "figure5_pair_rdf_hse06")
outdir = normpath(joinpath(@__DIR__, "..", "figures"))
mkpath(outdir)
include(joinpath(@__DIR__, "tio_peak_metrics_common.jl"))

default(
    fontfamily="Helvetica",
    linewidth=2.8,
    framestyle=:box,
    grid=false,
    dpi=300,
    size=(980, 760),
    guidefontsize=19,
    tickfontsize=15,
    legendfontsize=13,
    titlefontsize=18,
    background_color=:white,
    foreground_color=:black,
    background_color_legend=:white,
)

const OI_BLUE = RGB(0 / 255, 114 / 255, 178 / 255)
const OI_PURPLE = RGB(204 / 255, 121 / 255, 167 / 255)

const DATASETS = [
    (
        label="HSE06 SLHMC accepted",
        dir="vasp6_slhmc_mace_fixed_hse06_32length",
        source=:rdf_out,
        color=:black,
        linestyle=:solid,
        linewidth=2.2,
    ),
    (
        label="PBE-adapted MACE MD",
        dir="mace_pimd_nvt_48_trainednpt300K_240th",
        source=:rdf_out,
        color=OI_BLUE,
        linestyle=:solid,
        linewidth=2.8,
    ),
    (
        label="HSE06-adapted MACE MD",
        dir="mace_pimd_nvt_hse06_48_trainednpt300K_240th",
        source=:rdf_out,
        color=OI_PURPLE,
        linestyle=:solid,
        linewidth=2.8,
    ),
]

const PAIRS = [
    (
        pair=(1, 1),
        filename="rdf_TiTi.out",
        csvname="rdf_TiTi.csv",
        panel="a",
        title="Ti-Ti",
        ylabel="gTi-Ti(r)",
        xlim=(0.9, 5.0),
        ylim=(0, 7.2),
    ),
    (
        pair=(2, 2),
        filename="rdf_OO.out",
        csvname="rdf_OO.csv",
        panel="b",
        title="O-O",
        ylabel="gO-O(r)",
        xlim=(0.9, 5.0),
        ylim=(0, 9.0),
    ),
    (
        pair=(1, 2),
        filename="rdf_TiO.out",
        csvname="rdf_TiO.csv",
        panel="c",
        title="Ti-O",
        ylabel="gTi-O(r)",
        xlim=(0.9, 5.0),
        ylim=(0, 11.5),
    ),
]

function legend_only_plot(entries; ncols=3)
    p = plot(
        xlim=(0, 1),
        ylim=(0, 1),
        legend=:top,
        legend_column=ncols,
        framestyle=:none,
        grid=false,
        axis=false,
        ticks=nothing,
        margin=0Plots.mm,
    )
    for entry in entries
        plot!(
            p,
            [0, 1],
            [NaN, NaN];
            label=entry.label,
            color=entry.color,
            linestyle=entry.linestyle,
            linewidth=entry.linewidth,
        )
    end
    return p
end

function read_rdf_pair(path, pair)
    r = Float64[]
    g = Float64[]
    open(path, "r") do io
        for line in eachline(io)
            cols = split(line)
            length(cols) >= 5 || continue
            i = tryparse(Int, cols[1])
            j = tryparse(Int, cols[2])
            dist = tryparse(Float64, cols[3])
            rdf = tryparse(Float64, cols[5])
            i === nothing && continue
            j === nothing && continue
            dist === nothing && continue
            rdf === nothing && continue
            (i, j) == pair || continue
            push!(r, dist * BOHR_TO_ANGSTROM)
            push!(g, rdf)
        end
    end
    isempty(r) && error("No RDF data for pair $pair in $path")
    return r, g
end

function read_training_rdf_csv(path)
    r = Float64[]
    g = Float64[]
    open(path, "r") do io
        readline(io)
        for line in eachline(io)
            cols = split(line, ",")
            length(cols) >= 2 || continue
            dist = tryparse(Float64, cols[1])
            rdf = tryparse(Float64, cols[2])
            dist === nothing && continue
            rdf === nothing && continue
            push!(r, dist)
            push!(g, rdf)
        end
    end
    isempty(r) && error("No training RDF data in $path")
    return r, g
end
function peak_in_window(r, g, rmin, rmax)
    idx = findall(x -> rmin <= x <= rmax, r)
    isempty(idx) && return (NaN, NaN)
    k = idx[argmax(g[idx])]
    return r[k], g[k]
end

plots = []
summary_path = joinpath(datadir, "fig_nvt48_rdf_pairs_vs_slhmc_summary.csv")

open(summary_path, "w") do io
    println(io, "pair,dataset,dir,peak_r_A,peak_g,peak_r_se_A,coordination_mean,coordination_se")

    for (ip, pairinfo) in enumerate(PAIRS)
        p = plot(
            xlabel=ip == length(PAIRS) ? "r (Å)" : "",
            ylabel=pairinfo.ylabel,
            xlim=pairinfo.xlim,
            ylim=pairinfo.ylim,
            legend=false,
            left_margin=7Plots.mm,
            bottom_margin=ip == length(PAIRS) ? 6Plots.mm : 3Plots.mm,
            top_margin=3Plots.mm,
            right_margin=4Plots.mm,
            xticks=1:1:5,
        )

        for dataset in DATASETS
            path = joinpath(datadir, dataset.dir, pairinfo.filename)
            isfile(path) || error("Missing RDF file: $path")
            r, g = read_rdf_pair(path, pairinfo.pair)
            plot!(
                p,
                r,
                g;
                label=dataset.label,
                color=dataset.color,
                linestyle=dataset.linestyle,
                linewidth=dataset.linewidth,
            )

            peak_r_legacy, peak_g = peak_in_window(r, g, pairinfo.xlim[1], pairinfo.xlim[2])
            peak_window = pairinfo.pair == (1, 1) ? (3.0, 4.0) : pairinfo.pair == (2, 2) ? (2.3, 3.2) : (1.6, 2.2)
            frame_distances, _ = pair_distances_by_frame(datadir, dataset.dir, pairinfo.pair)
            peak_r, peak_se = peak_and_se_interpolated(frame_distances, peak_window)
            coord_mean = NaN
            coord_se = NaN
            if pairinfo.pair == (1, 2)
                frame_coord = frame_coordination_stats(datadir, dataset.dir)
                coord_mean = mean(frame_coord)
                coord_se = block_bootstrap_mean_se(frame_coord)
            end
            pair_label = replace(String(pairinfo.filename), "rdf_" => "", ".out" => "")
            @printf(io, "%s,%s,%s,%.8f,%.8f,%.8f,%.8f,%.8f\n", pair_label, dataset.label, dataset.dir, peak_r, peak_g, peak_se, coord_mean, coord_se)
        end

        annotate!(
            p,
            pairinfo.xlim[1] + 0.11 * (pairinfo.xlim[2] - pairinfo.xlim[1]),
            pairinfo.ylim[2] - 0.10 * (pairinfo.ylim[2] - pairinfo.ylim[1]),
            text("($(pairinfo.panel)) $(pairinfo.title)", 12, :black),
        )

        push!(plots, p)
    end
end

legend_plot = legend_only_plot(DATASETS; ncols=3)

fig = plot(
    legend_plot,
    plots[1],
    plots[2],
    plots[3];
    layout=@layout([a{0.18h}; b c d]),
    size=(1320, 500),
    margin=3Plots.mm,
)
outfile = joinpath(outdir, "fig_nvt48_rdf_pairs_vs_slhmc.pdf")
savefig(fig, outfile)

println("Wrote $outfile")
println("Wrote $summary_path")
