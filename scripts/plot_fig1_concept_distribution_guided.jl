#!/usr/bin/env julia

using Random
using Printf
using LinearAlgebra
using Plots
using LaTeXStrings

repo = normpath(joinpath(@__DIR__, ".."))
outdir = joinpath(repo, "figures")
mkpath(outdir)

default(
    fontfamily="Helvetica",
    linewidth=2.2,
    framestyle=:box,
    grid=false,
    dpi=300,
    size=(1500, 650),
    guidefontsize=16,
    tickfontsize=12,
    legendfontsize=11,
    titlefontsize=15,
    background_color=:white,
    foreground_color=:black,
)

const LOWER_BLUE = RGB(48 / 255, 95 / 255, 214 / 255)
const TARGET_RED = RGB(220 / 255, 84 / 255, 79 / 255)
const SAMPLE_BLACK = RGBA(0, 0, 0, 0.65)

function make_cov(σx, σy, θ)
    c, s = cos(θ), sin(θ)
    R = [c -s; s c]
    return R * Diagonal([σx^2, σy^2]) * R'
end

function sample_gaussian(rng, μ, Σ, n)
    L = cholesky(Symmetric(Σ)).L
    Z = randn(rng, 2, n)
    X = L * Z .+ μ
    return eachrow(X')
end

function ellipse_points(μ, Σ, k; n=400)
    vals, vecs = eigen(Symmetric(Σ))
    A = vecs * Diagonal(sqrt.(vals)) * k
    t = range(0, 2π; length=n)
    xs = Float64[]
    ys = Float64[]
    for τ in t
        pt = μ .+ A * [cos(τ), sin(τ)]
        push!(xs, pt[1])
        push!(ys, pt[2])
    end
    return xs, ys
end

function style_axes!(p; ylabel_text="")
    plot!(p;
        xlim=(-3.9, 6.1),
        ylim=(-2.8, 5.0),
        xlabel="",
        ylabel="",
        yguide_position=:left,
        ticks=nothing,
        legend=false,
        bottom_margin=18Plots.mm,
        top_margin=3Plots.mm,
        left_margin=40Plots.mm,
        right_margin=5Plots.mm,
    )
end

function add_target_contours!(p, μ, Σ)
    for (idx, k) in enumerate((1.2, 2.0, 2.8, 3.6))
        xs, ys = ellipse_points(μ, Σ, k)
        plot!(p, xs, ys; color=TARGET_RED, alpha=0.58 - 0.08 * (idx - 1), linewidth=2.0 - 0.12 * (idx - 1))
    end
end

function ann_rel!(p, x, y, txt)
    annotate!(p, ((x, y), txt))
end

function add_lower_contours!(p, μ, Σ)
    for (idx, k) in enumerate((1.2, 2.0, 2.8))
        xs, ys = ellipse_points(μ, Σ, k)
        plot!(p, xs, ys; color=LOWER_BLUE, alpha=0.45 - 0.08 * (idx - 1), linewidth=1.8, linestyle=:dash)
    end
end

rng = MersenneTwister(12)
μ_target = [1.6, 1.15]
Σ_target = make_cov(1.65, 0.95, π / 6)
μ_lower = [0.35, 0.55]
Σ_lower = make_cov(0.95, 0.72, π / 7)

lower_pts = collect(sample_gaussian(rng, μ_lower, Σ_lower, 84))
guided_pts = collect(sample_gaussian(rng, μ_target, Σ_target, 98))

missing_target = [
    [2.85, 2.45],
    [3.25, 1.9],
    [3.75, 1.35],
]

p1 = plot()
style_axes!(p1; ylabel_text="Configuration coordinate 2")
add_target_contours!(p1, μ_target, Σ_target)
add_lower_contours!(p1, μ_lower, Σ_lower)
scatter!(p1, first.(lower_pts), last.(lower_pts); color=LOWER_BLUE, alpha=0.9, markersize=7, markerstrokewidth=0)
scatter!(p1, first.(missing_target), last.(missing_target); markershape=:circle, markersize=13, markercolor=:white, markerstrokecolor=TARGET_RED, markerstrokewidth=2.5)
ann_rel!(p1, 0.03, 0.82, text("Sampled by lower-level ML", 14, LOWER_BLUE, :left))
ann_rel!(p1, 0.44, 0.93, text("Target Boltzmann distribution", 14, TARGET_RED, :left))
ann_rel!(p1, 0.69, 0.77, text("Missing target\nconfigurations", 14, TARGET_RED, :left))
ann_rel!(p1, 0.10, 0.12, text("Training set inherits lower-level sampling bias", 12, :black, :left))
ann_rel!(p1, 0.10, 0.08, text(L"P_{\mathrm{train}}(\mathbf{R}) \approx P_{\mathrm{ML}}(\mathbf{R})", 14, :black, :left))
ann_rel!(p1, 0.10, 0.045, text(L"P_{\mathrm{ML}}(\mathbf{R}) \neq P_{\mathrm{target}}(\mathbf{R})", 14, :black, :left))
ann_rel!(p1, -0.18, 0.50, text("Configuration coordinate 2", 18, :black, rotation=90))
ann_rel!(p1, 0.50, -0.045, text("Configuration coordinate 1", 18, :black))
title!(p1, "(a) Conventional fine-tuning")

p2 = plot()
style_axes!(p2; ylabel_text="")
add_target_contours!(p2, μ_target, Σ_target)
scatter!(p2, first.(guided_pts), last.(guided_pts); color=SAMPLE_BLACK, markersize=6.5, markerstrokewidth=0)
ann_rel!(p2, 0.08, 0.79, text("SLHMC proposal stream", 14, :black, :left))
ann_rel!(p2, 0.49, 0.89, text("Accepted according to\ntarget-functional energies", 14, TARGET_RED, :left))
ann_rel!(p2, 0.10, 0.12, text("Target-anchored data generation for fine-tuning", 12, :black, :left))
ann_rel!(p2, 0.10, 0.08, text(L"P_{\mathrm{train}}(\mathbf{R}) \propto P_{\mathrm{target}}(\mathbf{R})", 14, :black, :left))
ann_rel!(p2, 0.10, 0.045, text(L"\mathrm{near\ the\ adaptive\ SLHMC\ chain}", 14, :black, :left))
ann_rel!(p2, 0.50, -0.045, text("Configuration coordinate 1", 18, :black))
title!(p2, "(b) Target-distribution-guided fine-tuning with SLHMC")

fig = plot(p1, p2; layout=(1, 2), size=(1500, 650), margin=4Plots.mm)
savefig(fig, joinpath(outdir, "fig1_concept_distribution_matched_finetuning.pdf"))
@printf("Wrote %s\n", joinpath(outdir, "fig1_concept_distribution_matched_finetuning.pdf"))
