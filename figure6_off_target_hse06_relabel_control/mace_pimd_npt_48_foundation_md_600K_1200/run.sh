#!/usr/bin/env bash
set -eu

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${script_dir}"

source ./env.sh

if [ ! -x "${PIMD_MACE_BIN}" ]; then
  echo "PIMD executable not found: ${PIMD_MACE_BIN}" >&2
  exit 1
fi

if [ ! -s "mace_mp_0_small.model" ]; then
  echo "Foundation model not found: ${script_dir}/mace_mp_0_small.model" >&2
  echo "Run ./download_foundation_model.sh before starting MD, or update mace_infer_options.yaml." >&2
  exit 1
fi

np="${1:-1}"
shift || true

mpirun -np "${np}" "${PIMD_MACE_BIN}" "$@"
