#!/usr/bin/env python3
from __future__ import annotations

import argparse
import csv
import random
import shutil
from pathlib import Path

from ase.io import read, write


def parse_args() -> argparse.Namespace:
    here = Path(__file__).resolve().parent
    default_md = here.parent / "mace_pimd_npt_48_foundation_md_600K_1200"
    parser = argparse.ArgumentParser(
        description="Select MACE MD XSF snapshots and prepare HSE06 VASP inputs."
    )
    parser.add_argument(
        "--xsf-dir",
        type=Path,
        default=default_md / "sampling" / "structures",
        help="Directory containing sampled XSF files.",
    )
    parser.add_argument(
        "--out-dir",
        type=Path,
        default=here / "vasp_jobs",
        help="Output directory for numbered VASP jobs.",
    )
    parser.add_argument(
        "--templates-dir",
        type=Path,
        default=here / "templates",
        help="Directory containing INCAR.hse06_static, KPOINTS, and POTCAR.",
    )
    parser.add_argument("--burn-in", type=int, default=100)
    parser.add_argument("--count", type=int, default=600)
    parser.add_argument("--seed", type=int, default=123)
    parser.add_argument(
        "--force",
        action="store_true",
        help="Remove and recreate the output directory.",
    )
    return parser.parse_args()


def main() -> None:
    args = parse_args()

    xsf_files = sorted(args.xsf_dir.glob("*.xsf"))
    pool = xsf_files[args.burn_in :]
    if len(pool) < args.count:
        raise SystemExit(
            f"Need {args.count} structures after burn-in, but found {len(pool)} "
            f"from {args.xsf_dir} (total XSF files: {len(xsf_files)})."
        )

    incar = args.templates_dir / "INCAR.hse06_static"
    kpoints = args.templates_dir / "KPOINTS"
    potcar = args.templates_dir / "POTCAR"
    for path in (incar, kpoints, potcar):
        if not path.is_file():
            raise SystemExit(f"Missing template file: {path}")

    if args.out_dir.exists():
        if not args.force:
            raise SystemExit(f"{args.out_dir} already exists; use --force to recreate it.")
        shutil.rmtree(args.out_dir)
    args.out_dir.mkdir(parents=True)

    selected = sorted(random.Random(args.seed).sample(pool, args.count))
    records = []
    for job_index, xsf_path in enumerate(selected, 1):
        job_dir = args.out_dir / f"{job_index:04d}"
        job_dir.mkdir()
        atoms = read(xsf_path)
        write(job_dir / "POSCAR", atoms, format="vasp", direct=True, vasp5=True)
        shutil.copy2(incar, job_dir / "INCAR")
        shutil.copy2(kpoints, job_dir / "KPOINTS")
        shutil.copy2(potcar, job_dir / "POTCAR")
        records.append(
            {
                "job": f"{job_index:04d}",
                "source_xsf": str(xsf_path.resolve()),
                "source_index": xsf_path.stem,
            }
        )

    with (args.out_dir / "selected_structures.csv").open("w", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=["job", "source_index", "source_xsf"])
        writer.writeheader()
        writer.writerows(records)

    print(f"Prepared {len(records)} HSE06 jobs in {args.out_dir}")
    print(f"Selection list: {args.out_dir / 'selected_structures.csv'}")


if __name__ == "__main__":
    main()
