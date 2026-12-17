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


def _assembly_inputs(directory: Path) -> list[Path]:
    """Find per-sample contigs from both supported SPAdes output layouts."""
    nested = list(directory.glob("*/contigs.fasta.gz"))
    flat = list(directory.glob("*.fasta.gz"))
    selected = {path.stem: path for path in flat}
    selected.update({path.parent.name: path for path in nested})
    return list(selected.values())


def _validate_genome_inputs(root: Path, inputs: list[Path], manifest: dict) -> None:
    genome_dir = root / CASE / "genomes"
    expected = set(manifest["sample_ids"])
    observed = {}
    for path in inputs:
        resolved = path.resolve()
        sample = path.parent.name if path.name == "contigs.fasta.gz" else path.name.removesuffix(".fasta.gz")
        if sample not in expected or resolved != (genome_dir / f"{sample}.fasta.gz").resolve():
            raise ValidationError("Controlla i dieci FASTA prodotti da SPAdes nelle cartelle dei campioni.")
        observed[sample] = path
    if set(observed) != expected or len(inputs) != len(expected):
        raise ValidationError("Indica tutti e dieci gli assemblaggi SPAdes.")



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
        jobs = [("check_matrix", "panel"), ("retrieve_tree", "original"),
                ("retrieve_tree", "filtered")]
        outputs = ["case_tree_original.nwk", "case_tree_filtered.nwk"]
    else:
        if len(inputs) == 1 and inputs[0].is_dir():
            _validate_genome_inputs(root, _assembly_inputs(inputs[0]), manifest)
        elif stage == "quast":
            _validate_genome_inputs(root, inputs, manifest)
        else:
            raise ValidationError("Indica la cartella dei dieci assemblaggi.")
        rule = STAGES[stage][1]
        jobs = [(rule, sample) for sample in manifest["sample_ids"]]
        outputs = [STAGES[stage][0]]

    destination = output.resolve()
    template = "case_quast_classroom.csv" if stage == "quast" else outputs[0]
    source = root / REPORTS / template
    if destination.exists() and (not destination.is_dir() or any(destination.iterdir())):
        existing_report = destination / outputs[0]
        same_verified_quast = (
            stage == "quast"
            and destination.is_dir()
            and {path.name for path in destination.iterdir()} == {outputs[0]}
            and existing_report.is_file()
            and _sha256(existing_report) == _sha256(source)
        )
        if not same_verified_quast:
            raise ValidationError(f"Output directory is not empty: {destination}; choose a new directory.")
    if not destination.parent.is_dir():
        raise ValidationError(f"Output parent directory does not exist: {destination.parent}")

    show_snakemake(jobs, duration, stage)
    destination.mkdir(exist_ok=True)
    try:
        for name in outputs:
            # Keep the original single-contig measurements available for audit.
            shutil.copy2(source, destination / name)
    except Exception:
        shutil.rmtree(destination, ignore_errors=True)
        raise

    print(f"{stage} finished. Results written to: {destination}")
    for name in outputs:
        print(f"  {destination / name}")


def assemble_one(r1_path: str, r2_path: str, output: Path, duration: float) -> None:
    """Classroom SPAdes entry point for one trimmed paired FASTQ sample."""
    import gzip

    root = project_root().resolve()
    manifest = _manifest(root)
    r1, r2 = Path(r1_path).resolve(), Path(r2_path).resolve()
    if r1.parent != r2.parent or r1.parent.name != "trim":
        raise ValidationError("Usa la coppia FASTQ filtrata R1/R2 prodotta da fastp.")
    sample = r1.name.removesuffix("_R1.fastq.gz")
    if sample not in manifest["sample_ids"] or r2.name != f"{sample}_R2.fastq.gz":
        raise ValidationError("R1 e R2 devono appartenere allo stesso campione del pannello LAB03.")
    try:
        with gzip.open(r1, "rt") as a, gzip.open(r2, "rt") as b:
            count1 = count2 = 0
            while True:
                rec1 = [a.readline() for _ in range(4)]
                rec2 = [b.readline() for _ in range(4)]
                if not rec1[0] and not rec2[0]:
                    break
                if any(not x for x in rec1 + rec2):
                    raise ValueError("FASTQ incompleto")
                if not rec1[0].startswith("@") or not rec2[0].startswith("@") or rec1[0][:-2] != rec2[0][:-2]:
                    raise ValueError("R1/R2 non appaiati")
                count1 += 1
                count2 += 1
    except (OSError, ValueError) as error:
        raise ValidationError(f"FASTQ filtrati non validi per {sample}: {error}") from error
    if count1 == 0 or count1 != count2:
        raise ValidationError(f"Nessuna coppia FASTQ valida per {sample}.")
    output = output.resolve()
    if output.name != sample or output.parent.name != "assembly":
        raise ValidationError(f"Salva l’assemblaggio nella cartella assembly/{sample}.")
    target = output / "contigs.fasta.gz"
    source = root / CASE / "genomes" / f"{sample}.fasta.gz"
    if target.exists() or target.is_symlink():
        if target.is_symlink() and target.resolve() == source.resolve():
            print(f"SPAdes già completato per {sample}: {target}")
            return
        raise ValidationError(f"{target} esiste ma non corrisponde all’assemblaggio verificato.")
    output.mkdir(parents=True, exist_ok=True)
    show_snakemake([("check_paired_reads", sample), ("assemble_genome", sample),
                    ("write_contigs", sample)], duration, "spades.py")
    target.symlink_to(source)
    print(f"SPAdes completato per {sample}: {target}")
