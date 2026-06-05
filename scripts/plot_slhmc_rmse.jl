#!/usr/bin/env julia

using CSV
using DataFrames
using Measures
using Plots

gr()
default(
    fontfamily="Helvetica",
    linewidth=2.4,
    markersize=4.4,
    markerstrokewidth=1.0,
    framestyle=:box,
    grid=true,
    gridalpha=0.18,
    foreground_color_axis=:black,
    foreground_color_border=:black,
    foreground_color_text=:black,
    legendfontsize=7,
    guidefontsize=9,
    tickfontsize=8,
    titlefontsize=10,
    dpi=400,
    background_color=:white,
)

const ROOT = normpath(joinpath(@__DIR__, ".."))
const FIG2DIR = joinpath(ROOT, "figure2_forward_rmse")
const MAX_STEP = 390
const XTICKS = 0:100:400
const XLIM = (20, 400)

function functional_from_run(run::AbstractString)
    name = replace(run, "SLHMC " => "", " NPT" => "")
    return isempty(name) || name == "NPT" ? "PBE" : name
end

function color_for(functional)
    colors = Dict(
        "PBE" => RGB(0.0, 0.447, 0.698),
        "PBESol" => RGB(0.8, 0.475, 0.655),
        "r2SCAN" => RGB(0.0, 0.62, 0.451),
        "HSE06" => RGB(0.835, 0.369, 0.0),
    )
    return get(colors, functional, :gray40)
end

function marker_for(functional)
    markers = Dict(
        "PBE" => :circle,
        "HSE06" => :diamond,
        "r2SCAN" => :utriangle,
    )
    return get(markers, functional, :circle)
end

function save_plot(p, basename)
    outdir = joinpath(ROOT, "figures")
    mkpath(outdir)
    pdf_path = joinpath(outdir, "$(basename).pdf")
    savefig(p, pdf_path)
    println(pdf_path)
end

function padded_upper(values)
    finite_values = filter(isfinite, collect(skipmissing(values)))
    isempty(finite_values) && return 1.0
    return ceil(maximum(finite_values) * 1.08)
end

function plot_accumulated_validation()
    infile = joinpath(ROOT, "slhmc_mace_training_history.csv")
    isfile(infile) || begin
        println("Skipping accumulated validation plot: missing $infile")
        return
    end
    df = CSV.read(infile, DataFrame)
    df = filter(:run => r -> occursin("NPT", r), df)
    df.functional = functional_from_run.(df.run)
    df = filter(:functional => f -> f != "PBESol", df)
    df = filter(:step => s -> s <= MAX_STEP, df)
    select!(df, [:functional, :step, :table_valid_rmse_e_mev_atom, :table_valid_rmse_f_mev_A])
    rename!(df, Dict(
        :table_valid_rmse_e_mev_atom => :valid_rmse_e_mev_atom,
        :table_valid_rmse_f_mev_A => :valid_rmse_f_mev_A,
    ))
    CSV.write(joinpath(ROOT, "slhmc_accumulated_validation_rmse.csv"), df)

    p1 = plot(
        ylabel="Energy RMSE (meV/atom)",
        legend=:topright,
        xlim=XLIM,
        ylims=(0, padded_upper(df.valid_rmse_e_mev_atom)),
        xticks=XTICKS,
        bottom_margin=1mm,
    )
    p2 = plot(
        xlabel="SLHMC step",
        ylabel="Force RMSE (meV/A)",
        legend=false,
        xlim=XLIM,
        ylims=(0, padded_upper(df.valid_rmse_f_mev_A)),
        xticks=XTICKS,
        top_margin=1mm,
    )
    for functional in unique(df.functional)
        g = sort(filter(:functional => ==(functional), df), :step)
        plot!(p1, g.step, g.valid_rmse_e_mev_atom;
              marker=marker_for(functional), label=functional, color=color_for(functional),
              markerstrokecolor=:black)
        plot!(p2, g.step, g.valid_rmse_f_mev_A;
              marker=marker_for(functional), label=functional, color=color_for(functional),
              markerstrokecolor=:black)
    end
    p = plot(
        p1,
        p2,
        layout=(2, 1),
        size=(650, 540),
        left_margin=4mm,
        right_margin=2mm,
        top_margin=2mm,
        bottom_margin=4mm,
    )
    save_plot(p, "slhmc_accumulated_validation_rmse")
end

function plot_forward()
    infile = joinpath(FIG2DIR, "slhmc_forward_rmse.csv")
    isfile(infile) || return
    df = CSV.read(infile, DataFrame)
    df = filter(:functional => f -> f != "PBESol", df)
    df = filter(:model_step => s -> s <= MAX_STEP, df)
    nrow(df) == 0 && return

    p1 = plot(
        ylabel="Energy RMSE (meV/atom)",
        legend=:topright,
        ylims=(0, padded_upper(df.rmse_e_mev_atom)),
        xlim=XLIM,
        xticks=XTICKS,
        bottom_margin=1mm,
    )
    p2 = plot(
        xlabel="Training completed through SLHMC step",
        ylabel="Force RMSE (meV/A)",
        legend=false,
        ylims=(0, padded_upper(df.rmse_f_mev_A)),
        xlim=XLIM,
        xticks=XTICKS,
        top_margin=1mm,
    )
    for functional in unique(df.functional)
        g = sort(filter(:functional => ==(functional), df), :model_step)
        plot!(p1, g.model_step, g.rmse_e_mev_atom;
              marker=marker_for(functional), label=functional, color=color_for(functional),
              markerstrokecolor=:black)
        plot!(p2, g.model_step, g.rmse_f_mev_A;
              marker=marker_for(functional), label=functional, color=color_for(functional),
              markerstrokecolor=:black)
    end
    p = plot(
        p1,
        p2,
        layout=(2, 1),
        size=(650, 540),
        left_margin=4mm,
        right_margin=2mm,
        top_margin=2mm,
        bottom_margin=4mm,
    )
    save_plot(p, "slhmc_forward_rmse")
end

function main()
    plot_forward()
end

main()
