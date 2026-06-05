#!/usr/bin/env bash
set -eu

model_cache="mace_mp_0_small.model"
model_url="https://github.com/ACEsuit/mace-foundations/releases/download/mace_mp_0/2023-12-10-mace-128-L0_energy_epoch-249.model"
tmp_file="${model_cache}.tmp"

if [ -s "${model_cache}" ]; then
  exit 0
fi

rm -f "${tmp_file}"
curl -fL --retry 3 --retry-delay 2 -o "${tmp_file}" "${model_url}"
mv "${tmp_file}" "${model_cache}"
