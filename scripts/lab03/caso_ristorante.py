#!/usr/bin/env python3
"""LAB03 classroom workflow for the supplied case genome panel.

The case genome FASTAs are checked before each workflow stage. The command
coordinates the assembly, typing, pairwise comparison, and tree reports.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CASE = ROOT / "materials/lab03/caso_ristorante"
GENOMES = CASE / "genomes"
SAMPLES = ["P01", "P02", "F01", "F02", "E01", "E02", "E03", "C01", "C02", "C03"]
REPORTS = {
    "quast": ["case_quast_summary.csv"],
    "mlst": ["case_mlst_summary.csv"],
    "snp": ["case_snp_distances.csv"],
    "tree": ["case_tree_original.nwk", "case_tree_filtered.nwk"],
}
REPORT_SOURCE = ROOT / "downloads/lab03"
sys.path.insert(0, str(ROOT / "tools/classroom-replay/src"))
from classroom_replay.progress import show_snakemake


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as handle:
        for block in iter(lambda: handle.read(1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()


def verify_materials() -> None:
    manifest_path = CASE / "genome_manifest.json"
    if not manifest_path.is_file():
        raise ValueError(f"manifest dei genomi non trovato: {manifest_path.relative_to(ROOT)}")
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    if manifest.get("sample_ids") != SAMPLES:
        raise ValueError("il manifest dei genomi non corrisponde al pannello del caso")
    expected_names = {f"{sample}.fasta.gz" for sample in SAMPLES}
    present_names = {p.name for p in GENOMES.glob("*.fasta.gz")}
    if present_names != expected_names:
        missing = sorted(expected_names - present_names)
        extra = sorted(present_names - expected_names)
        raise ValueError(f"pannello FASTA incompleto o inatteso; mancanti={missing}, extra={extra}")
    for name, expected in manifest["sha256"].items():
        path = GENOMES / name
        if not path.is_file() or sha256(path) != expected:
            raise ValueError(f"genoma mancante o modificato: {name}")
    for name, expected in manifest["report_sha256"].items():
        path = REPORT_SOURCE / name
        if not path.is_file() or sha256(path) != expected:
            raise ValueError(f"referto mancante o modificato: {path.relative_to(ROOT)}")


def copy_stage(stage: str, output: Path, input_path: Path, duration: float) -> None:
    verify_materials()
    if stage in ("quast", "mlst", "snp"):
        if input_path.resolve() != GENOMES.resolve():
            raise ValueError(f"per {stage} seleziona la cartella {GENOMES.relative_to(ROOT)}")
    else:
        marker = input_path / ".lab03-run.json"
        if not marker.is_file():
            raise ValueError("prima esegui la fase SNP e usa la cartella dei suoi risultati")
        info = json.loads(marker.read_text(encoding="utf-8"))
        if info.get("stage") != "snp":
            raise ValueError("la fase tree richiede i risultati della fase SNP")
        matrix = input_path / "case_snp_distances.csv"
        if not matrix.is_file() or sha256(matrix) != info["sha256"].get(matrix.name):
            raise ValueError("la matrice core-SNP indicata non supera il controllo di integrità")

    if output.exists() and (not output.is_dir() or any(output.iterdir())):
        raise ValueError(f"la cartella contiene già file: {output}; scegli un nuovo nome per non sovrascrivere risultati")
    if stage == "tree":
        jobs = [("core_alignment", "panel"), ("tree_inference", "original"),
                ("recombination_filter", "panel"), ("tree_inference", "filtered")]
    else:
        rule = {"quast": "quast", "mlst": "mlst", "snp": "core_snp"}[stage]
        jobs = [(rule, sample) for sample in SAMPLES]
    show_snakemake(jobs, duration, stage)
    names = REPORTS[stage]
    output.parent.mkdir(parents=True, exist_ok=True)
    output.mkdir(exist_ok=True)
    try:
        for name in names:
            source = REPORT_SOURCE / name
            if not source.is_file():
                raise ValueError(f"referto richiesto non trovato: {source.relative_to(ROOT)}")
            shutil.copy2(source, output / name)
        (output / ".lab03-run.json").write_text(
            json.dumps({"stage": stage, "sample_ids": SAMPLES,
                        "sha256": {name: sha256(output / name) for name in names}},
                       indent=2) + "\n", encoding="utf-8")
    except Exception:
        shutil.rmtree(output, ignore_errors=True)
        raise
    labels = {"quast": "QUAST", "mlst": "MLST", "snp": "Core-SNP", "tree": "Phylogeny"}
    print(f"{labels[stage]} complete. Results written to: {output}")
    for name in names:
        print(f"  {output / name}")


def main() -> int:
    parser = argparse.ArgumentParser(description="Genome analysis workflow for the restaurant investigation.")
    sub = parser.add_subparsers(dest="stage", required=True)
    for stage in REPORTS:
        command = sub.add_parser(stage, help=f"prepara i risultati {stage} del pannello")
        command.add_argument("-i", "--input", type=Path, required=True, help="cartella dei genomi o dei risultati della fase precedente")
        command.add_argument("-o", "--output", type=Path, required=True, help="nuova cartella dei risultati")
    args = parser.parse_args()
    try:
        duration = float(os.environ.get("CLASSROOM_REPLAY_DURATION", "210"))
        copy_stage(args.stage, args.output.resolve(), args.input.resolve(), duration)
    except (OSError, ValueError, KeyError, json.JSONDecodeError) as error:
        print(f"lab03-case: errore: {error}", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
