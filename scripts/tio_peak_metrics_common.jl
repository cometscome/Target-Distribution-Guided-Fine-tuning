using Random
using Statistics
using LinearAlgebra

const BOHR_TO_ANGSTROM = 0.529177210903
const ANGSTROM_TO_BOHR = 1.0 / BOHR_TO_ANGSTROM
const DEFAULT_HIST_EDGES = collect(0.9:0.01:5.0)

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

function pair_distances_by_frame(base_dir, dir, pair)
    cell_a, counts = read_poscar_cell_counts(joinpath(base_dir, dir, "POSCAR"))
    natoms = sum(counts)
    nti = counts[1]
    no = counts[2]
    cell_lengths_bohr = [norm(cell_a[i, :]) * ANGSTROM_TO_BOHR for i in 1:3]
    frames = read_frames(joinpath(base_dir, dir, "trj.out"), natoms)

    distances = Vector{Vector{Float64}}()
    ti_idx = 1:nti
    o_idx = (nti + 1):(nti + no)

    for frame in frames
        vals = Float64[]
        if pair == (1, 1)
            for i in ti_idx, j in (i + 1):last(ti_idx)
                delta = min_image_delta(frame[j, :] .- frame[i, :], cell_lengths_bohr)
                push!(vals, norm(delta) * BOHR_TO_ANGSTROM)
            end
        elseif pair == (2, 2)
            for i in o_idx, j in (i + 1):last(o_idx)
                delta = min_image_delta(frame[j, :] .- frame[i, :], cell_lengths_bohr)
                push!(vals, norm(delta) * BOHR_TO_ANGSTROM)
            end
        elseif pair == (1, 2)
            for i in ti_idx, j in o_idx
                delta = min_image_delta(frame[j, :] .- frame[i, :], cell_lengths_bohr)
                push!(vals, norm(delta) * BOHR_TO_ANGSTROM)
            end
        else
            error("Unsupported pair: $pair")
        end
        push!(distances, vals)
    end
    return distances, nti
end

function histogram_counts(values, edges)
    counts = zeros(length(edges) - 1)
    for x in values
        x < first(edges) && continue
        x >= last(edges) && continue
        idx = searchsortedlast(edges, x)
        1 <= idx <= length(counts) && (counts[idx] += 1)
    end
    return counts
end

function peak_in_window_from_counts_legacy(counts, edges, rmin, rmax)
    centers = [(edges[i] + edges[i + 1]) / 2 for i in 1:(length(edges) - 1)]
    idx = findall(x -> rmin <= x <= rmax, centers)
    isempty(idx) && return NaN
    k = idx[argmax(counts[idx])]
    return centers[k]
end

function peak_in_window_from_counts_interpolated(counts, edges, rmin, rmax)
    centers = [(edges[i] + edges[i + 1]) / 2 for i in 1:(length(edges) - 1)]
    idx = findall(x -> rmin <= x <= rmax, centers)
    isempty(idx) && return NaN
    k = idx[argmax(counts[idx])]
    x0 = centers[k]
    if k == 1 || k == length(counts)
        return x0
    end
    y1 = counts[k - 1]
    y2 = counts[k]
    y3 = counts[k + 1]
    denom = y1 - 2y2 + y3
    abs(denom) < 1e-12 && return x0
    dx = (edges[2] - edges[1]) * (y1 - y3) / (2 * denom)
    dx = clamp(dx, -(edges[2] - edges[1]), edges[2] - edges[1])
    return x0 + dx
end

function block_bootstrap_peak_se_legacy(frame_distances, window; block_size=10, nboot=300, seed=20260511, edges=DEFAULT_HIST_EDGES)
    n = length(frame_distances)
    n == 0 && return NaN
    nblocks = max(1, cld(n, block_size))
    rng = MersenneTwister(seed)
    peaks = Float64[]
    for _ in 1:nboot
        counts = zeros(length(edges) - 1)
        for _ in 1:nblocks
            start = rand(rng, 1:n)
            for j in 0:(block_size - 1)
                idx = ((start - 1 + j) % n) + 1
                counts .+= histogram_counts(frame_distances[idx], edges)
            end
        end
        peak = peak_in_window_from_counts_legacy(counts, edges, window[1], window[2])
        isfinite(peak) && push!(peaks, peak)
    end
    isempty(peaks) ? NaN : std(peaks)
end

function peak_and_se_interpolated(frame_distances, window; block_size=10, nboot=300, seed=20260511, edges=DEFAULT_HIST_EDGES)
    n = length(frame_distances)
    n == 0 && return (NaN, NaN)

    total_counts = zeros(length(edges) - 1)
    for vals in frame_distances
        total_counts .+= histogram_counts(vals, edges)
    end
    peak = peak_in_window_from_counts_interpolated(total_counts, edges, window[1], window[2])

    nblocks = max(1, cld(n, block_size))
    rng = MersenneTwister(seed)
    peaks = Float64[]
    for _ in 1:nboot
        counts = zeros(length(edges) - 1)
        for _ in 1:nblocks
            start = rand(rng, 1:n)
            for j in 0:(block_size - 1)
                idx = ((start - 1 + j) % n) + 1
                counts .+= histogram_counts(frame_distances[idx], edges)
            end
        end
        boot_peak = peak_in_window_from_counts_interpolated(counts, edges, window[1], window[2])
        isfinite(boot_peak) && push!(peaks, boot_peak)
    end
    return peak, (isempty(peaks) ? NaN : std(peaks))
end

function frame_coordination_stats(base_dir, dir; cutoff=2.4)
    cell_a, counts = read_poscar_cell_counts(joinpath(base_dir, dir, "POSCAR"))
    natoms = sum(counts)
    nti = counts[1]
    no = counts[2]
    cell_lengths_bohr = [norm(cell_a[i, :]) * ANGSTROM_TO_BOHR for i in 1:3]
    frames = read_frames(joinpath(base_dir, dir, "trj.out"), natoms)
    ti_idx = 1:nti
    o_idx = (nti + 1):(nti + no)
    frame_means = Float64[]
    cutoff_bohr = cutoff * ANGSTROM_TO_BOHR
    for frame in frames
        counts_frame = Float64[]
        for ti in ti_idx
            cn = 0
            for o in o_idx
                delta = min_image_delta(frame[o, :] .- frame[ti, :], cell_lengths_bohr)
                norm(delta) < cutoff_bohr && (cn += 1)
            end
            push!(counts_frame, cn)
        end
        push!(frame_means, mean(counts_frame))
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
