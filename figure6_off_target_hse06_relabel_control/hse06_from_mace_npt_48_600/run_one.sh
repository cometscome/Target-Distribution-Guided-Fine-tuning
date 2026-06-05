#!/usr/bin/env bash
set -eu

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${script_dir}"

source ./env.sh

if [ "$#" -ne 1 ]; then
  echo "Usage: $0 JOB_DIR" >&2
  exit 2
fi

job_dir="$1"
if [ ! -d "${job_dir}" ]; then
  echo "Job directory not found: ${job_dir}" >&2
  exit 1
fi

vasp_cmd="${VASP_CMD:-}"
if [ -z "${vasp_cmd}" ]; then
  echo "Set VASP_CMD first, for example:" >&2
  echo "  export VASP_CMD='mpirun -np 1 ${VASP_BIN}'" >&2
  exit 1
fi

if [ ! -x "${VASP_BIN}" ]; then
  echo "VASP executable not found or not executable: ${VASP_BIN}" >&2
  exit 1
fi

(
  cd "${job_dir}"
  if [ -s OUTCAR ] && grep -q "Voluntary context switches" OUTCAR; then
    echo "Already complete: ${job_dir}"
    exit 0
  fi
  if [ -e OUTCAR ]; then
    echo "Cleaning incomplete outputs: ${job_dir}"
    rm -f CHG CHGCAR CONTCAR DOSCAR EIGENVAL IBZKPT OSZICAR OUTCAR PCDAT \
      REPORT VASPSTDOUT WAVECAR XDATCAR fort.57 vasprun.xml
  fi
  echo "Starting: ${job_dir}"
  echo "CUDA_VISIBLE_DEVICES=${CUDA_VISIBLE_DEVICES:-unset}"
  echo "VASP_CMD=${vasp_cmd}"
  ${vasp_cmd} > VASPSTDOUT 2>&1
  echo "Finished: ${job_dir}"
)
