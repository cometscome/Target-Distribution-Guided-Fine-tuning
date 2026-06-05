using Printf
using LaTeXStrings
using Plots

repo = normpath(joinpath(@__DIR__, ".."))
outdir = normpath(joinpath(@__DIR__, "..", "figures"))
mkpath(outdir)

default(
    fontfamily="Helvetica",
    linewidth=2.4,
    markersize=5,
    framestyle=:box,
    grid=false,
    dpi=300,
    background_color=:white,
    foreground_color=:black,
    background_color_legend=:white,
)

const OI_BLUE = RGB(0 / 255, 114 / 255, 178 / 255)
const OI_ORANGE = RGB(230 / 255, 159 / 255, 0 / 255)
const OI_SKY = RGB(86 / 255, 180 / 255, 233 / 255)
const OI_GREEN = RGB(0 / 255, 158 / 255, 115 / 255)
const OI_YELLOW = RGB(240 / 255, 228 / 255, 66 / 255)
const OI_PURPLE = RGB(204 / 255, 121 / 255, 167 / 255)
const OI_VERMILLION = RGB(213 / 255, 94 / 255, 0 / 255)
const EXP_GRAY = RGB(120 / 255, 120 / 255, 120 / 255)

function parse_csv(path)
    lines = readlines(path)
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

function f(row, key)
    parse(Float64, row[key])
end

function read_hmc(path)
    steps = Int[]
    moves = Int[]
    last = Float64[]
    total = Float64[]
    for line in eachline(path)
        cols = split(line)
        length(cols) == 4 || continue
        step = tryparse(Int, cols[1])
        move = tryparse(Int, cols[2])
        lratio = tryparse(Float64, cols[3])
        tratio = tryparse(Float64, cols[4])
        if step !== nothing && move !== nothing && lratio !== nothing && tratio !== nothing
            push!(steps, step)
            push!(moves, move)
            push!(last, lratio)
            push!(total, tratio)
        end
    end
    return steps, moves, last, total
end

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
    for (label, color, linestyle, marker) in entries
        plot!(
            p,
            [0, 1],
            [NaN, NaN];
            label=label,
            color=color,
            linestyle=linestyle,
            marker=marker,
            markersize=4.5,
            markerstrokewidth=0.8,
            linewidth=2.0,
        )
    end
    return p
end

function save_nvt_functional_metrics()
    path = joinpath(repo, "functional_training_rdf", "functional_training_rdf_metrics.csv")
    isfile(path) || begin
        println("Skipping NVT functional metrics: missing $path")
        return
    end
    rows = parse_csv(path)
    temps = ["300K", "600K"]
    funcs = ["VASP default", "PBEsol", "r2SCAN", "HSE06"]
    colors = [:black, OI_BLUE, OI_ORANGE, OI_PURPLE]

    plots = []
    for (metric, ylabel) in [
        ("TiO_peak_r_A", "Ti-O peak position (A)"),
        ("TiO_peak_g", "Ti-O peak height"),
        ("TiO_CN_lt_2p4", "CN, r < 2.4 A"),
    ]
        p = plot(xlabel="functional", ylabel=ylabel, legend=:topright, size=(720, 480))
        for (it, temp) in enumerate(temps)
            ys = Float64[]
            xs = collect(1:length(funcs)) .+ (it == 1 ? -0.08 : 0.08)
            for func in funcs
                matchrow = findfirst(r -> r["temperature"] == temp && r["functional"] == func, rows)
                push!(ys, matchrow === nothing ? NaN : f(rows[matchrow], metric))
            end
            scatter!(p, xs, ys; label=temp, color=it == 1 ? :black : :gray45, marker=:circle)
            plot!(p, xs, ys; label=false, color=it == 1 ? :black : :gray45)
        end
        plot!(p, xticks=(1:length(funcs), funcs), xrotation=25)
        push!(plots, p)
    end
    fig = plot(plots...; layout=(3, 1), size=(760, 980), margin=5Plots.mm)
    savefig(fig, joinpath(outdir, "fig_nvt_functional_metrics.pdf"))
end

function save_nvt_rdf_error()
    path = joinpath(repo, "nvt_rdf_pairs_compare_metrics.csv")
    isfile(path) || begin
        println("Skipping NVT RDF error summary: missing $path")
        return
    end
    rows = parse_csv(path)
    pairs = ["Ti-O", "Ti-Ti", "O-O"]
    datasets = [
        "MACE HSE06 48 atoms 150th",
        "MACE HSE06 48 atoms 240th",
        "MACE HSE06-trained NVT 216 atoms",
        "MACE PBE-trained NVT 216 atoms",
        "MACE foundation NVT 216 atoms",
    ]
    labels = ["HSE06 150", "HSE06 240", "HSE06 NVT 216", "PBE NVT 216", "foundation"]
    colors = [OI_BLUE, OI_SKY, OI_PURPLE, OI_ORANGE, :gray35]

    plots = []
    for pair in pairs
        ys = Float64[]
        for dataset in datasets
            idx = findfirst(r -> r["pair"] == pair && r["dataset"] == dataset, rows)
            push!(ys, idx === nothing ? NaN : f(rows[idx], "l2_to_slhmc_first_shell"))
        end
        p = bar(labels, ys; label=false, color=colors, ylabel="first-shell L2 error", title=pair, xrotation=35)
        push!(plots, p)
    end
    fig = plot(plots...; layout=(3, 1), size=(760, 980), margin=5Plots.mm)
    savefig(fig, joinpath(outdir, "fig_nvt_rdf_error.pdf"))
end

function save_hmc_acceptance_moves()
    max_step = 390
    datasets = [
        ("NVT PBE", "vasp6_slhmc_mace_fast_128length", :black),
        ("NVT r2SCAN", "vasp6_slhmc_mace_fast_r2scan_128length", OI_ORANGE),
        ("NVT HSE06", "vasp6_slhmc_mace_fast_hse06_128length_2", OI_PURPLE),
        ("NPT PBE", "vasp6_slhmc_mace_npt_fast_128length_600K", :gray35),
        ("NPT HSE06", "vasp6_slhmc_mace_npt_fast_hse06_128length_600K", OI_VERMILLION),
    ]

    p1 = plot(
        xlabel="",
        ylabel="cumulative acceptance",
        ylim=(0.0, 0.82),
        xlim=(0, 400),
        xticks=0:100:400,
        legend=false,
        left_margin=7Plots.mm,
    )
    p2 = plot(
        xlabel="SLHMC step",
        ylabel="adapted HMC moves",
        yscale=:log2,
        xlim=(0, 400),
        xticks=0:100:400,
        yticks=([4, 8, 16, 32, 64, 128], ["4", "8", "16", "32", "64", "128"]),
        ylim=(3.5, 140),
        legend=false,
        left_margin=7Plots.mm,
        bottom_margin=5Plots.mm,
    )

    plotted = false
    legend_entries = Tuple{String,Any,Any,Any}[]
    for (label, dir, color) in datasets
        path = joinpath(repo, "hmc_logs", dir, "hmc.out")
        isfile(path) || continue
        steps, moves, _, total = read_hmc(path)
        keep = steps .<= max_step
        steps = steps[keep]
        moves = moves[keep]
        total = total[keep]
        isempty(steps) && continue
        ls = startswith(label, "NPT") ? :dash : :solid
        marker = startswith(label, "NPT") ? :square : :circle
        plot!(p1, steps, total; label=false, color=color, linestyle=ls, marker=marker, markersize=4.5, linewidth=2.0)
        plot!(p2, steps, moves; label=false, color=color, linestyle=ls, marker=marker, markersize=4.5, linewidth=2.0)
        push!(legend_entries, (label, color, ls, marker))
        plotted = true
    end
    plotted || begin
        println("Skipping HMC acceptance/moves figure: no hmc.out files found in source_data")
        return
    end
    annotate!(p1, 38, 0.77, text("(a)", 11, :black))
    annotate!(p2, 38, 110, text("(b)", 11, :black))

    legend_plot = legend_only_plot(legend_entries; ncols=3)
    fig = plot(
        legend_plot,
        p1,
        p2;
        layout=@layout([a{0.17h}; b{0.42h}; c{0.41h}]),
        size=(980, 860),
        margin=4Plots.mm,
    )
    savefig(fig, joinpath(outdir, "fig_hmc_acceptance_moves.pdf"))
end

function save_npt_cell()
    rows = parse_csv(joinpath(repo, "figure6_npt_cell", "npt_cell_vs_step.csv"))
    targets = parse_csv(joinpath(repo, "figure6_npt_cell", "npt_cell_slhmc_targets.csv"))

    function series(label)
        sort([r for r in rows if r["series"] == label], by=r -> f(r, "slhmc_step"))
    end

    series_specs = [
        ("PBE-trained MACE", "PBE SLHMC", "PBE MACE", "PBE SLHMC", :black, :circle),
        ("HSE06-trained MACE", "HSE06 SLHMC", "HSE06 MACE", "HSE06 SLHMC", OI_PURPLE, :diamond),
    ]

    metric_specs = [
        ("avg_a", "target_a", L"a\ (\mathrm{\AA})", (4.25, 5.0), "(a)", 0.095, 0.13, 0.5, 4.59056),
        ("avg_b", "target_b", L"b\ (\mathrm{\AA})", (4.25, 5.0), "(b)", 0.095, 0.13, 0.5, 4.59056),
        ("avg_c", "target_c", L"c\ (\mathrm{\AA})", (2.5, 3.25), "(c)", 0.095, 0.13, 0.5, 2.95660),
        ("avg_volume_per_formula", "target_volume_per_formula", L"\mathrm{volume\ per\ TiO_2}\ (\mathrm{\AA}^3)", (30.8, 33.3), "(d)", 0.145, 0.13, 1.0, 31.1529),
    ]

    function add_series!(p, xs, ys; color, marker, label)
        plot!(
            p,
            xs,
            ys;
            label=label,
            color=color,
            marker=marker,
            markersize=4.5,
            markerstrokewidth=0.8,
            linewidth=2.0,
        )
    end

    target_styles = [:dash, :dot]

    plots = []
    for (idx, (col, tcol, ylabel, ylim, panel_label, xfrac, yfrac, scale, exp_ref)) in enumerate(metric_specs)
        p = plot(
            xlabel="SLHMC training step",
            ylabel=ylabel,
            legend=idx == 1 ? :topright : false,
            legendfontsize=8,
            xlim=(0, 610),
            ylim=ylim,
            xticks=0:100:600,
            title="",
            widen=false,
        )
        for (j, (_, target_label, _, legend_target, color, _)) in enumerate(series_specs)
            target_idx = findfirst(r -> r["series"] == target_label, targets)
            target_idx === nothing && continue
            hline!(
                p,
                [scale * f(targets[target_idx], tcol)];
                label=idx == 1 ? legend_target : false,
                color=color,
                linestyle=target_styles[j],
                linewidth=1.8,
                alpha=0.8,
            )
        end
        hline!(
            p,
            [exp_ref];
            label=idx == 1 ? "Experiment (300 K)" : false,
            color=EXP_GRAY,
            linestyle=:dashdot,
            linewidth=1.8,
            alpha=0.9,
        )
        for (_, (series_label, _target_label, legend_series, _legend_target, color, marker)) in enumerate(series_specs)
            rows_series = series(series_label)
            isempty(rows_series) && continue
            add_series!(
                p,
                [f(r, "slhmc_step") for r in rows_series],
                [scale * f(r, col) for r in rows_series];
                color=color,
                marker=marker,
                label=idx == 1 ? legend_series : false,
            )
        end
        xlims!(p, (0, 610))
        ylims!(p, ylim)
        xrange = xlims(p)
        yrange = ylims(p)
        annotate!(
            p,
            xrange[1] + xfrac * (xrange[2] - xrange[1]),
            yrange[2] - yfrac * (yrange[2] - yrange[1]),
            text(panel_label, 11, :black),
        )
        push!(plots, p)
    end
    fig = plot(plots...; layout=(2, 2), size=(1020, 780), margin=5Plots.mm)
    savefig(fig, joinpath(outdir, "fig_npt_cell_vs_step.pdf"))
end

save_hmc_acceptance_moves()
save_npt_cell()

println("Wrote manuscript PDF figures to $outdir")
