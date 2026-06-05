#!/usr/bin/env julia

using Printf
using Plots

const BOHR_TO_ANGSTROM = 0.529177210903

repo = normpath(joinpath(@__DIR__, ".."))
datadir = joinpath(repo, "figure6_npt_cell", "vasp6_slhmc_mace_npt_fixed_hse06_4length")
outdir = joinpath(repo, "figures")
mkpath(outdir)

default(
    fontfamily="Helvetica",
    linewidth=2.4,
    framestyle=:box,
    grid=false,
    dpi=300,
    size=(1200, 920),
    guidefontsize=16,
    tickfontsize=12,
    legendfontsize=11,
    titlefontsize=14,
    background_color=:white,
    foreground_color=:black,
)

function read_pair_rdf(path, pair_i, pair_j)
    r = Float64[]
    g = Float64[]
    for line in eachline(path)
        cols = split(line)
        length(cols) >= 5 || continue
        i = tryparse(Int, cols[1])
        j = tryparse(Int, cols[2])
        dist = tryparse(Float64, cols[3])
        rdf = tryparse(Float64, cols[5])
        (i === nothing || j === nothing || dist === nothing || rdf === nothing) && continue
        i == pair_i && j == pair_j || continue
        push!(r, dist * BOHR_TO_ANGSTROM)
        push!(g, rdf)
    end
    return r, g
end

const GUIDE_COLOR = RGB(94 / 255, 129 / 255, 172 / 255)

function panel!(pair_i, pair_j, panel_label, panel_title; xlim, ylim, guides=Float64[], label_x_frac=0.72, label_y_frac=0.95)
    r, g = read_pair_rdf(joinpath(datadir, "rdf.out"), pair_i, pair_j)
    p = plot(
        r, g;
        color=:black,
        linewidth=2.5,
        xlabel="r (Å)",
        ylabel="g(r)",
        xlim=xlim,
        ylim=ylim,
        legend=false,
        left_margin=7Plots.mm,
        bottom_margin=6Plots.mm,
        top_margin=3Plots.mm,
        right_margin=6Plots.mm,
    )
    for x in guides
        vline!(p, [x]; color=GUIDE_COLOR, linestyle=:dashdot, linewidth=1.8, alpha=0.95, label=false)
    end
    annotate!(p, xlim[1] + label_x_frac * (xlim[2] - xlim[1]), ylim[1] + label_y_frac * (ylim[2] - ylim[1]), text("($panel_label) $panel_title", 12, :black, :left))
    return p
end

p_tio = panel!(1, 2, "a", "Ti--O"; xlim=(1.45, 5.0), ylim=(0, 19.5), guides=[1.9486, 1.9800], label_x_frac=0.74, label_y_frac=0.95)
p_titi = panel!(1, 1, "b", "Ti--Ti"; xlim=(2.2, 6.2), ylim=(0, 26.5), guides=[2.9587, 3.5694, 4.5939], label_x_frac=0.70, label_y_frac=0.95)
p_oo = panel!(2, 2, "c", "O--O"; xlim=(2.0, 5.2), ylim=(0, 16.5), guides=[2.535, 2.778, 2.959], label_x_frac=0.72, label_y_frac=0.95)

fig = plot(p_tio, p_titi, p_oo; layout=(3, 1), size=(920, 1200), margin=4Plots.mm)
savefig(fig, joinpath(outdir, "fig_hse06_npt_rdf_appendix.pdf"))
@printf("Wrote %s\n", joinpath(outdir, "fig_hse06_npt_rdf_appendix.pdf"))
