#!/usr/bin/env bash
set -eu

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
pimd_root="$(cd "${script_dir}/../../.." && pwd)"
workspace_root="$(cd "${pimd_root}/.." && pwd)"

export NVHPC="${NVHPC:-/opt/nvidia/hpc_sdk/Linux_x86_64/25.3}"
export VASP_BIN="${VASP_BIN:-${pimd_root}/lib/vasp6/vasp.6.5.1.modified/bin/vasp_std}"
export VASP_NP="${VASP_NP:-1}"

export PATH="${NVHPC}/cuda/12.8/bin:${NVHPC}/compilers/bin:${NVHPC}/comm_libs/mpi/bin:/opt/ompi-cuda/bin:${PATH}"

mkl_lib="/opt/intel/oneapi/mkl/2025.3/lib"
ompi_lib="/opt/ompi-cuda/lib"
ucx_lib="/opt/ucx-cuda/lib"
nv_compiler_lib="${NVHPC}/compilers/lib"
nv_math_lib="${NVHPC}/math_libs/12.8/lib64"
nv_cuda_lib="${NVHPC}/cuda/12.8/lib64"
nv_nccl_lib="${NVHPC}/comm_libs/12.8/nccl/lib"
nv_qd_lib="${NVHPC}/compilers/extras/qd/lib"

export LD_LIBRARY_PATH="${mkl_lib}:${ompi_lib}:${ucx_lib}:${nv_compiler_lib}:${nv_math_lib}:${nv_cuda_lib}:${nv_nccl_lib}:${nv_qd_lib}${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"

export OMP_NUM_THREADS="${OMP_NUM_THREADS:-1}"
export MKL_NUM_THREADS="${MKL_NUM_THREADS:-1}"

if [ -n "${PIMD_MACE_CUDA_VISIBLE_DEVICES:-}" ]; then
  export CUDA_VISIBLE_DEVICES="${PIMD_MACE_CUDA_VISIBLE_DEVICES}"
elif [ -z "${CUDA_VISIBLE_DEVICES:-}" ]; then
  export CUDA_VISIBLE_DEVICES=0
fi

if [ -z "${VASP_CMD:-}" ]; then
  export VASP_CMD="mpirun -np ${VASP_NP} ${VASP_BIN}"
fi
