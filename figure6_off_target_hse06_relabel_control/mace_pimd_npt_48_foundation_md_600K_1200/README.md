# TiO2 48-Atom MACE Foundation NPT Sampling at 600 K

This directory runs `nbead = 1` NPT MD for the 48-atom rutile TiO2 cell using
the MACE-MP-0 small foundation model.

It is the NPT/600 K counterpart of:

`../mace_pimd_nvt_48_foundation_md_1200`

Sampling setup:

- `ensemble = NPT`
- `npt_type = PPHEX`
- `box_anis = OFF`
- `temperature = 600 K`
- `dt = 1.0 fs`
- `nstep = 130000`
- `iprint_trj = 100`
- `iprint_xsf_mace = 100`
- `istep_train_mace = 99999999`, which enables the MACE XSF output path
  without triggering training during this MD run
- MACE sampling structures are written under `sampling/structures`

With these settings the trajectory length is about 130 ps, and one structure
is written every 100 fs. If the first 10 ps are discarded as equilibration,
about 1200 structures remain for later random selection.

Run:

```bash
./clean_run.sh
./run.sh 1 > standard.out 2>&1
```

`mace_infer_options.yaml` points to the local `mace_mp_0_small.model`
foundation model.
