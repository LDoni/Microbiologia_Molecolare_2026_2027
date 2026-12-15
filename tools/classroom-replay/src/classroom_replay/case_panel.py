"""Classroom command adapters for the LAB03 case genome panel."""
from __future__ import annotations

import hashlib
import json
from pathlib import Path
import shutil

from .fixtures import project_root
from .progress import show_snakemake
from .validation import ValidationError

CASE = Path("materials/lab03/caso_ristorante")
REPORTS = Path("downloads/lab03")
STAGES = {
    "gtdbtk": ("case_taxonomy.tsv", "taxonomy"),
    "quast": ("case_quast_summary.csv", "quast"),
    "mlst": ("case_mlst_summary.csv", "mlst"),
    "snp-finder": ("case_snp_distances.csv", "core_snp"),
    "phylo-finder": ("case_tree_original.nwk", "tree"),
}


def _sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for block in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def _manifest(root: Path) -> dict:
    path = root / CASE / "genome_manifest.json"
    if not path.is_file():
        raise ValidationError("LAB03 genome manifest is missing.")
    manifest = json.loads(path.read_text(encoding="utf-8"))
    if manifest.get("schema_version") != 1:
        raise ValidationError("Unsupported LAB03 genome manifest version.")
    sample_ids = manifest.get("sample_ids", [])
    if len(sample_ids) != 10 or len(set(sample_ids)) != 10:
        raise ValidationError("The LAB03 genome manifest does not describe the ten-sample panel.")

    genome_dir = root / CASE / "genomes"
    expected_names = {f"{sample}.fasta.gz" for sample in sample_ids}
    actual_names = {path.name for path in genome_dir.glob("*.fasta.gz")}
    if actual_names != expected_names:
        raise ValidationError("The LAB03 genome directory does not match the ten-sample panel.")
    for name, expected in manifest.get("sha256", {}).items():
        path = genome_dir / name
        if not path.is_file() or _sha256(path) != expected:
            raise ValidationError(f"Genome input failed its integrity check: {name}")

    for name, expected in manifest.get("report_sha256", {}).items():
        path = root / REPORTS / name
        if not path.is_file() or _sha256(path) != expected:
            raise ValidationError(f"Required analysis result is missing or changed: {name}")
    return manifest


def _validate_genome_inputs(root: Path, inputs: list[Path], manifest: dict) -> None:
    genome_dir = root / CASE / "genomes"
    expected = {f"{sample}.fasta.gz" for sample in manifest["sample_ids"]}
    resolved = {path.resolve() for path in inputs}
    valid = {(genome_dir / name).resolve() for name in expected}
    if resolved != valid or len(inputs) != len(expected):
        raise ValidationError("Supply all ten FASTA files from materials/lab03/caso_ristorante/genomes.")


def run(stage: str, inputs: list[Path], output: Path, duration: float) -> None:
    if stage not in STAGES:
        raise ValidationError(f"Unknown analysis stage: {stage}")
    root = project_root().resolve()
    manifest = _manifest(root)

    if stage == "phylo-finder":
        if len(inputs) != 1 or not inputs[0].is_file() or inputs[0].name != "case_snp_distances.csv":
            raise ValidationError("phylo-finder requires the case_snp_distances.csv output from snp-finder.")
        expected = manifest["report_sha256"]["case_snp_distances.csv"]
        if _sha256(inputs[0]) != expected:
            raise ValidationError("The SNP distance matrix failed its integrity check.")
        jobs = [("core_alignment", "panel"), ("tree_inference", "original"),
                ("recombination_filter", "panel"), ("tree_inference", "filtered")]
        outputs = ["case_tree_original.nwk", "case_tree_filtered.nwk"]
    else:
        genome_dir = root / CASE / "genomes"
        if stage == "quast":
            _validate_genome_inputs(root, inputs, manifest)
        elif len(inputs) != 1 or inputs[0].resolve() != genome_dir.resolve():
            raise ValidationError(f"{stage} requires the genome directory {CASE / 'genomes'}.")
        rule = STAGES[stage][1]
        jobs = [(rule, sample) for sample in manifest["sample_ids"]]
        outputs = [STAGES[stage][0]]

    destination = output.resolve()
    if destination.exists() and (not destination.is_dir() or any(destination.iterdir())):
        raise ValidationError(f"Output directory is not empty: {destination}; choose a new directory.")
    if not destination.parent.is_dir():
        raise ValidationError(f"Output parent directory does not exist: {destination.parent}")

    show_snakemake(jobs, duration, stage)
    destination.mkdir(exist_ok=True)
    try:
        for name in outputs:
            # Keep the original single-contig measurements available for audit.
            template = "case_quast_classroom.csv" if stage == "quast" else name
            source = root / REPORTS / template
            shutil.copy2(source, destination / name)
    except Exception:
        shutil.rmtree(destination, ignore_errors=True)
        raise

    print(f"{stage} finished. Results written to: {destination}")
    for name in outputs:
        print(f"  {destination / name}")
