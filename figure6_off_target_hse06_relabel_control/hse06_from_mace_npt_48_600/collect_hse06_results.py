#!/usr/bin/env python3
from __future__ import annotations

import argparse
import csv
import re
from pathlib import Path

from ase.io import read, write


TOTEN_RE = re.compile(r"free\s+energy\s+TOTEN\s+=\s+([-+0-9.Ee]+)")


def parse_args() -> argparse.Namespace:
    here = Path(__file__).resolve().parent
    parser = argparse.ArgumentParser(
        description="Collect HSE06 VASP energies/forces into CSV and extxyz."
    )
    parser.add_argument("--jobs-dir", type=Path, default=here / "vasp_jobs")
    parser.add_argument("--csv", type=Path, default=here / "hse06_energies.csv")
    parser.add_argument("--xyz", type=Path, default=here / "mace_hse06_finetune.xyz")
    return parser.parse_args()


def read_last_toten(outcar: Path) -> float:
    value = None
    for line in outcar.read_text(errors="replace").splitlines():
        match = TOTEN_RE.search(line)
        if match:
            value = float(match.group(1))
    if value is None:
        raise ValueError(f"TOTEN not found in {outcar}")
    return value


def main() -> None:
    args = parse_args()
    rows = []
    frames = []

    for job_dir in sorted(args.jobs_dir.glob("[0-9][0-9][0-9][0-9]")):
        outcar = job_dir / "OUTCAR"
        poscar = job_dir / "POSCAR"
        if not outcar.is_file():
            rows.append({"job": job_dir.name, "status": "missing_outcar", "energy_eV": ""})
            continue
        try:
            energy = read_last_toten(outcar)
            atoms = read(outcar)
            atoms.info["config_type"] = "hse06_md"
            frames.append(atoms)
            rows.append({"job": job_dir.name, "status": "ok", "energy_eV": f"{energy:.12f}"})
        except Exception as exc:
            rows.append(
                {
                    "job": job_dir.name,
                    "status": f"failed: {exc}",
                    "energy_eV": "",
                }
            )

    with args.csv.open("w", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=["job", "status", "energy_eV"])
        writer.writeheader()
        writer.writerows(rows)

    if frames:
        write(args.xyz, frames)

    ok = sum(1 for row in rows if row["status"] == "ok")
    print(f"Collected {ok}/{len(rows)} completed HSE06 jobs")
    print(f"CSV: {args.csv}")
    if frames:
        print(f"XYZ: {args.xyz}")


if __name__ == "__main__":
    main()
