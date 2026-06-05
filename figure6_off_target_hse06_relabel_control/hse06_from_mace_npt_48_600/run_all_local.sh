#!/usr/bin/env bash
set -eu

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${script_dir}"

source ./env.sh

jobs_root="${1:-vasp_jobs}"
max_jobs="${MAX_JOBS:-1}"

if [ ! -d "${jobs_root}" ]; then
  echo "Jobs directory not found: ${jobs_root}" >&2
  exit 1
fi

running=0
for job_dir in "${jobs_root}"/[0-9][0-9][0-9][0-9]; do
  [ -d "${job_dir}" ] || continue
  echo "Queueing ${job_dir}"
  ./run_one.sh "${job_dir}" &
  running=$((running + 1))
  if [ "${running}" -ge "${max_jobs}" ]; then
    wait -n
    running=$((running - 1))
  fi
done

wait
