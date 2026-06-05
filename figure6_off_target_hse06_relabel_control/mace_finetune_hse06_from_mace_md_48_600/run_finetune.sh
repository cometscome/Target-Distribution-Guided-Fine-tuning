#!/usr/bin/env bash
set -eu

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${script_dir}"

source ./env.sh

export CUDA_VISIBLE_DEVICES="${CUDA_VISIBLE_DEVICES:-2}"
export OMP_NUM_THREADS="${OMP_NUM_THREADS:-1}"
export MKL_NUM_THREADS="${MKL_NUM_THREADS:-1}"

if [ ! -s mace_training.xyz ]; then
  echo "Training data missing: mace_training.xyz" >&2
  exit 1
fi

if [ ! -s mace_mp_0_small.model ]; then
  ./download_foundation_model.sh
fi

"${PIMD_MACE_TRAIN_PYTHON}" /home/nagai/pimd_mace/pimd/lib/mace/mace_train.py hse06_md_600
