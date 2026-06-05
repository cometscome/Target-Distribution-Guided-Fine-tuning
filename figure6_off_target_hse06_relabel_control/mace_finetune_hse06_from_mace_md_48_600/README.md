# MACE HSE06 fine-tune from 48-atom MACE MD labels

This directory fine-tunes the existing `mace_mp_0_small.model` foundation model
using the 600 HSE06 static labels generated in:

`../hse06_from_mace_md_48_600/mace_hse06_finetune.xyz`

Run:

```bash
./run_finetune.sh > train_mace.stdout 2>&1
```

The training helper writes its detailed log to `train_mace.log`. On success it
updates `TiO2.model` and archives the trained model under `mace_trained_models/`.
