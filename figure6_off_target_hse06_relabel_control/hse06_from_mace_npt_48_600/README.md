# HSE06 Labels from 48-Atom MACE NPT 600 K MD

This directory prepares 600 HSE06 static VASP calculations from the MACE
foundation-model NPT trajectory in:

`../mace_pimd_npt_48_foundation_md_600K_1200/sampling/structures`

The default selection discards the first 100 XSF files as burn-in and randomly
selects 600 structures with seed 123.

Prepare VASP inputs after the NPT trajectory has enough XSF files:

```bash
/home/nagai/pimd_mace/.venv-mace-test/bin/python make_vasp_inputs.py
```

This creates `vasp_jobs/0001` through `vasp_jobs/0600`, each containing
`POSCAR`, `INCAR`, `KPOINTS`, and `POTCAR`, plus
`vasp_jobs/selected_structures.csv`.

Run examples:

```bash
./run_one.sh vasp_jobs/0001
```

By default `env.sh` uses the GPU-enabled VASP executable:

```text
/home/nagai/pimd_mace/pimd/lib/vasp6/vasp.6.5.1.modified/bin/vasp_std
```

and runs it as `mpirun -np 1 ...`. Override the GPU or MPI rank count with:

```bash
export CUDA_VISIBLE_DEVICES=3
export VASP_NP=1
./run_one.sh vasp_jobs/0001
```

For simple local batching:

```bash
export MAX_JOBS=1
./run_all_local.sh vasp_jobs
```

After VASP jobs finish:

```bash
/home/nagai/pimd_mace/.venv-mace-test/bin/python collect_hse06_results.py
```

Outputs:

- `hse06_energies.csv`
- `mace_hse06_finetune.xyz`

Public-source-data note:

- This public copy keeps the aggregated relabeling products needed to document
  the workflow.
- Raw `vasp_jobs/0001` ... `0600` directories and `POTCAR` files are omitted.
