# TiO2 48-Atom NPT MD with HSE06 NPT-600-Label MACE at 300 K

This directory runs `nbead = 1` NPT MD for the 48-atom rutile TiO2 cell using
the MACE model fine-tuned from 600 HSE06 static labels selected from the
foundation-model NPT/600 K trajectory.

The model was produced in:

`../mace_finetune_hse06_from_mace_md_48_600`

MD setup matches the other 48-atom NPT machine-learning MD comparison runs:

- `ensemble = NPT`
- `npt_type = PPHEX`
- `box_anis = OFF`
- `temperature = 300 K`
- `dt = 1.0 fs`
- `nstep = 5000`
- `iprint_trj = 10`

Run:

```bash
./clean_run.sh
./run.sh 1 > standard.out 2>&1
```

`mace_infer_options.yaml` points to the local fine-tuned `TiO2.model`.
