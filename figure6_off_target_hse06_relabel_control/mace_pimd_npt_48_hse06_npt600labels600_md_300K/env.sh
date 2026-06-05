#!/usr/bin/env bash
set -eu

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

search_dir="${script_dir}"
workspace_root=""
while [ "${search_dir}" != "/" ]; do
  if [ -d "${search_dir}/third_party" ] && [ -d "${search_dir}/pimd" ]; then
    workspace_root="${search_dir}"
    break
  fi
  search_dir="$(dirname "${search_dir}")"
done

if [ -z "${workspace_root}" ]; then
  echo "Failed to locate workspace root from ${script_dir}" >&2
  exit 1
fi

pimd_root="${workspace_root}/pimd"

export PIMD_MACE_TRAIN_PYTHON="${PIMD_MACE_TRAIN_PYTHON:-${workspace_root}/.venv-mace-test/bin/python}"
export NVHPC="${NVHPC:-/opt/nvidia/hpc_sdk/Linux_x86_64/25.3}"

default_bin="${pimd_root}/build-vasp6-mace-libtorch-nvhpc-gpu/pimd.mpi.x"
if [ -z "${PIMD_MACE_BIN:-}" ]; then
  export PIMD_MACE_BIN="${default_bin}"
fi

export PATH="${NVHPC}/cuda/12.8/bin:${NVHPC}/compilers/bin:${NVHPC}/comm_libs/mpi/bin:${PATH}"

torch_libs="$(find "${workspace_root}/third_party/nvidia" -type d -name lib | paste -sd: -)"
export LD_LIBRARY_PATH="${workspace_root}/third_party/libtorch/lib:${torch_libs}:${NVHPC}/compilers/lib:${NVHPC}/comm_libs/mpi/lib:${NVHPC}/compilers/extras/qd/lib:/opt/intel/oneapi/mkl/2025.3/lib/intel64:${NVHPC}/math_libs/12.8/lib64:${NVHPC}/cuda/12.8/lib64:${NVHPC}/comm_libs/12.8/nccl/lib${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"

export OMP_NUM_THREADS="${OMP_NUM_THREADS:-1}"
export MKL_NUM_THREADS="${MKL_NUM_THREADS:-1}"

if [ -n "${PIMD_MACE_CUDA_VISIBLE_DEVICES:-}" ]; then
  export CUDA_VISIBLE_DEVICES="${PIMD_MACE_CUDA_VISIBLE_DEVICES}"
elif [ -z "${CUDA_VISIBLE_DEVICES:-}" ]; then
  export CUDA_VISIBLE_DEVICES=2
fi
