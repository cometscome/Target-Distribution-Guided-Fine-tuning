using Printf
using Plots

const BOHR_TO_ANGSTROM = 0.529177210903

repo = normpath(joinpath(@__DIR__, ".."))
datadir = joinpath(repo, "figure4_tio_rdf_evolution")
outdir = normpath(joinpath(@__DIR__, "..", "figures"))
mkpath(outdir)

default(
    fontfamily="Helvetica",
    linewidth=2.4,
    framestyle=:box,
    grid=false,
    dpi=300,
    size=(720, 520),
    guidefontsize=16,
    tickfontsize=13,
    legendfontsize=11,
    titlefontsize=15,
    background_color=:white,
    foreground_color=:black,
    background_color_legend=:white,
)

const OI_BLUE = RGB(0 / 255, 114 / 255, 178 / 255)
const OI_ORANGE = RGB(230 / 255, 159 / 255, 0 / 255)
const OI_PURPLE = RGB(204 / 255, 121 / 255, 167 / 255)

function read_tio_rdf(path)
    r = Float64[]
    g = Float64[]
    for line in eachline(path)
        cols = split(line)
        length(cols) >= 5 || continue
        pair_i = tryparse(Int, cols[1])
        pair_j = tryparse(Int, cols[2])
        dist = tryparse(Float64, cols[3])
        rdf = tryparse(Float64, cols[5])
        pair_i === nothing && continue
        pair_j === nothing && continue
        dist === nothing && continue
        rdf === nothing && continue
        pair_i == 1 && pair_j == 2 || continue
        push!(r, dist * BOHR_TO_ANGSTROM)
        push!(g, rdf)
    end
    return r, g
end

function collect_training_dirs(prefix)
    entries = Tuple{Int,String}[]
    pattern = Regex("^" * prefix * raw"_(\d+)th$")
    for name in readdir(datadir)
        m = match(pattern, name)
        m === nothing && continue
        step = parse(Int, m.captures[1])
        dir = joinpath(datadir, name)
        isfile(joinpath(dir, "rdf_TiO.out")) || continue
        push!(entries, (step, dir))
    end
    sort!(entries, by=x -> x[1])
    return entries
end

function make_legend_plot(labels, colors; linestyles=fill(:solid, length(labels)), linewidths=fill(2.4, length(labels)), ncols=3)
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
    for (label, color, linestyle, linewidth) in zip(labels, colors, linestyles, linewidths)
        plot!(p, [0, 1], [NaN, NaN]; label=label, color=color, linestyle=linestyle, linewidth=linewidth)
    end
    return p
end

function annotate_panel!(p, panel_label, panel_title)
    #annotate!(p, 1.78, 10.95, text("($panel_label) $panel_title", 12, :black))
    annotate!(p, 4.0, 5.95, text("($panel_label) $panel_title", 12, :black))

end

function add_tio_guides!(p)
    for x in (1.9486, 1.9800)
        vline!(p, [x]; color=:gray45, linestyle=:dashdot, linewidth=1.6, alpha=0.9, label=false)
    end
end

function plot_functional(; prefix, panel_label, panel_title, outfile=nothing, legend=false, selected_steps=nothing)
    foundation_path = joinpath(datadir, "mace_pimd_nvt_0", "rdf_TiO.out")
    foundation_r, foundation_g = read_tio_rdf(foundation_path)
    entries = collect_training_dirs(prefix)
    if selected_steps !== nothing
        keep = Set(selected_steps)
        entries = [(step, dir) for (step, dir) in entries if step in keep]
    end

    p = plot(
        xlabel="r (Å)",
        ylabel="gTi-O(r)",
        xlim=(1.45, 5.0),
        ylim=(0, 12),
        legend=legend,
        left_margin=7Plots.mm,
        bottom_margin=5Plots.mm,
        right_margin=4Plots.mm,
    )

    plot!(
        p,
        foundation_r,
        foundation_g;
        label="0 SLHMC steps",
        color=:black,
        linestyle=:dot,
        linewidth=3.2,
    )

    palette = cgrad(:viridis, max(length(entries), 2), categorical=true)
    for (idx, (step, dir)) in enumerate(entries)
        r, g = read_tio_rdf(joinpath(dir, "rdf_TiO.out"))
        plot!(
            p,
            r,
            g;
            label=@sprintf("%d SLHMC steps", step),
            color=palette[idx],
            linewidth=2.0,
        )
    end

    annotate_panel!(p, panel_label, panel_title)

    if outfile !== nothing
        savefig(p, joinpath(outdir, outfile))
        @printf("Wrote %s with %d trained curves\n", joinpath(outdir, outfile), length(entries))
    end
    return p
end

p_pbe = plot_functional(
    prefix="mace_pimd_nvt_trainednvt300K",
    panel_label="a",
    panel_title="PBE",
)

p_r2scan = plot_functional(
    prefix="mace_pimd_nvt_r2scan_trainednvt300K",
    panel_label="b",
    panel_title="r2SCAN",
)

p_hse06 = plot_functional(
    prefix="mace_pimd_nvt_hse06_trainednvt300K",
    panel_label="a",
    panel_title="HSE06",
    legend=:topright,
    selected_steps=[30, 150, 240],
)

function plot_step150_overlay(; outfile=nothing, legend=:topright)
    datasets = [
        ("foundation model (0 SLHMC steps)", joinpath(datadir, "mace_pimd_nvt_0", "rdf_TiO.out"), :black, :dot, 3.2),
        ("PBE, 150 SLHMC steps", joinpath(datadir, "mace_pimd_nvt_trainednvt300K_150th", "rdf_TiO.out"), OI_BLUE, :solid, 2.6),
        ("r2SCAN, 150 SLHMC steps", joinpath(datadir, "mace_pimd_nvt_r2scan_trainednvt300K_150th", "rdf_TiO.out"), OI_ORANGE, :solid, 2.6),
        ("HSE06, 150 SLHMC steps", joinpath(datadir, "mace_pimd_nvt_hse06_trainednvt300K_150th", "rdf_TiO.out"), OI_PURPLE, :solid, 2.6),
    ]

    p = plot(
        xlabel="r (Å)",
        ylabel="gTi-O(r)",
        xlim=(1.45, 5.0),
        ylim=(0, 12),
        legend=legend,
        left_margin=7Plots.mm,
        bottom_margin=5Plots.mm,
        right_margin=4Plots.mm,
    )

    for (label, path, color, linestyle, linewidth) in datasets
        isfile(path) || error("Missing RDF file: $path")
        r, g = read_tio_rdf(path)
        plot!(p, r, g; label=label, color=color, linestyle=linestyle, linewidth=linewidth)
    end

    annotate_panel!(p, "b", "150 SLHMC steps")

    if outfile !== nothing
        savefig(p, joinpath(outdir, outfile))
        @printf("Wrote %s\n", joinpath(outdir, outfile))
    end
    return p
end

p_overlay = plot_step150_overlay()

main_hse06 = plot(
    p_hse06,
    p_overlay;
    layout=(1, 2),
    size=(1260, 560),
    margin=4Plots.mm,
)
savefig(main_hse06, joinpath(outdir, "fig_nvt216_tio_rdf_hse06_main.pdf"))
@printf("Wrote %s\n", joinpath(outdir, "fig_nvt216_tio_rdf_hse06_main.pdf"))

appendix_entries = collect_training_dirs("mace_pimd_nvt_trainednvt300K")
appendix_labels = ["0 SLHMC steps"; [@sprintf("%d SLHMC steps", step) for (step, _) in appendix_entries]]
appendix_colors = vcat([:black], [cgrad(:viridis, max(length(appendix_entries), 2), categorical=true)[idx] for idx in eachindex(appendix_entries)])
appendix_linestyles = vcat([:dot], fill(:solid, length(appendix_entries)))
appendix_linewidths = vcat([3.2], fill(2.0, length(appendix_entries)))

p_pbe_app = plot_functional(
    prefix="mace_pimd_nvt_trainednvt300K",
    panel_label="a",
    panel_title="PBE",
)

p_r2scan_app = plot_functional(
    prefix="mace_pimd_nvt_r2scan_trainednvt300K",
    panel_label="b",
    panel_title="r2SCAN",
)

legend_appendix = make_legend_plot(
    appendix_labels,
    appendix_colors;
    linestyles=appendix_linestyles,
    linewidths=appendix_linewidths,
    ncols=3,
)

appendix_pbe_r2scan = plot(
    legend_appendix,
    p_pbe_app,
    p_r2scan_app;
    layout=@layout([a{0.18h}; b c]),
    size=(1400, 680),
    margin=4Plots.mm,
)
savefig(appendix_pbe_r2scan, joinpath(outdir, "fig_nvt216_tio_rdf_pbe_r2scan_appendix.pdf"))
@printf("Wrote %s\n", joinpath(outdir, "fig_nvt216_tio_rdf_pbe_r2scan_appendix.pdf"))

combined = plot(
    p_pbe,
    p_r2scan,
    p_hse06,
    p_overlay;
    layout=(2, 2),
    size=(1400, 1050),
    margin=5Plots.mm,
)
savefig(combined, joinpath(outdir, "fig_nvt216_tio_rdf_combined.pdf"))
@printf("Wrote %s\n", joinpath(outdir, "fig_nvt216_tio_rdf_combined.pdf"))
