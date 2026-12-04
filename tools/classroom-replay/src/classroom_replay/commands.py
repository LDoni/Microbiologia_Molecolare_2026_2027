from __future__ import annotations
import csv
import shutil
import json
from pathlib import Path
from .fixtures import load_manifest, project_root, toolkit_root
from .progress import show
from .validation import ValidationError, safe_output, validate_file, digest

def replay(activity: str, input_path: str, outdir: str, options: dict, duration: float) -> None:
    manifest = load_manifest()["activities"].get(activity)
    if not manifest:
        raise ValidationError(f"unsupported classroom command: {activity}")
    accepted = manifest["parameters"]
    for key, value in options.items():
        if value is not None and accepted.get(key) != value:
            raise ValidationError(f"unsupported parameter combination: {key}={value!r}")
    validate_file(Path(input_path), manifest["input_sha256"])
    destination = Path(outdir).resolve()
    safe_output(destination)
    show(["Reading input file", "Checking file format and options", "Matching prepared activity", "Preparing validated results", "Writing output files", "Checking output directory"], duration)
    destination.mkdir()
    source = project_root() / manifest["source_directory"]
    for name in manifest["outputs"]:
        item = source / name
        if not item.is_file():
            raise ValidationError(f"prepared fixture is unavailable: {item}")
        shutil.copy2(item, destination / name)
    missing = [name for name in manifest["outputs"] if not (destination / name).is_file()]
    if missing:
        raise ValidationError(f"output verification failed: {', '.join(missing)}")
    print(f"[replay] Completed {activity}; wrote {len(manifest['outputs'])} validated file(s) to {destination}")

def _pair(r1, r2):
    manifest = project_root() / "ecoli_outbreak/classroom_data/lab03_read_manifest.json"
    if not manifest.is_file():
        raise ValidationError("unsupported read pair; use the classroom E03_R1.fq and E03_R2.fq")
    data=json.loads(manifest.read_text())
    for sample, entry in data["samples"].items():
        reads=entry["reads"]
        if Path(r1).is_file() and Path(r2).is_file() and digest(Path(r1))==reads[0]["sha256"] and digest(Path(r2))==reads[1]["sha256"]: return sample,entry
    raise ValidationError("unsupported read pair; use matching supplied LAB03 R1/R2 files")

def lab03_fastqc(reads, outdir, duration):
    if len(reads)!=2: raise ValidationError("FastQC replay requires exactly one R1/R2 pair")
    sample,_=_pair(*reads); d=Path(outdir).resolve(); safe_output(d); show(["Reading FASTQ files","Checking paired-read format","Preparing QC report","Writing output"],duration); d.mkdir()
    (d/f"{sample}_fastqc.html").write_text(f"<html><body><h1>FastQC: {sample}</h1><p>Prepared classroom replay. Synthetic FASTQ syntax fixture; not sequencing data.</p></body></html>\n")
    print(f"[replay] Completed FastQC; wrote {d}")

def _lab03_demo_dir() -> Path:
    return toolkit_root() / "fixtures" / "lab03"


def _matches(path: Path, fixture: Path) -> bool:
    return path.is_file() and fixture.is_file() and digest(path) == digest(fixture)


def _workflow_matches(path: Path, name: str) -> bool:
    manifest = project_root() / "materials/lab03/workflow/provenance.json"
    if not path.is_file() or not manifest.is_file():
        return False
    expected = json.loads(manifest.read_text())["sha256"].get(name)
    return expected is not None and digest(path) == expected


def lab03_spades(r1, r2, outdir, duration):
    workflow = project_root() / "materials/lab03/workflow"
    if _workflow_matches(Path(r1), "demo_R1.fastq") and _workflow_matches(Path(r2), "demo_R2.fastq"):
        destination = Path(outdir).resolve()
        safe_output(destination)
        show(["Lettura della coppia FASTQ", "Preparazione dei contig", "Scrittura del risultato"], duration)
        destination.mkdir()
        shutil.copy2(workflow / "contigs.fasta", destination / "contigs.fasta")
        shutil.copy2(workflow / "provenance.json", destination / "provenance.json")
        (destination / "spades.log").write_text("Classroom replay: copied the three known artificial contigs. SPAdes was not executed.\n")
        print(f"Completato. Contig: {destination / 'contigs.fasta'}")
        return
    fixture = _lab03_demo_dir()
    demo_pair = _matches(Path(r1), fixture / "E03_R1.fq") and _matches(Path(r2), fixture / "E03_R2.fq")
    if demo_pair:
        source = fixture / "contigs.fasta"
        log = "Classroom replay copied a synthetic FASTA example for E03. No assembly was run.\n"
    else:
        sample, entry = _pair(r1, r2)
        source = project_root() / entry["assembly_source"]
        log = f"Classroom replay copied the prepared assembly for {sample}. No assembly was run.\n"
    validate_file(source, None)
    destination = Path(outdir).resolve()
    safe_output(destination)
    show(["Checking read pair", "Copying prepared FASTA"], duration)
    destination.mkdir()
    shutil.copy2(source, destination / "contigs.fasta")
    shutil.copy2(source, destination / "scaffolds.fasta")
    (destination / "spades.log").write_text(log)
    print(f"[replay] Completed SPAdes; wrote {destination}")


def lab03_quast(contigs, outdir, duration):
    path = Path(contigs)
    workflow = project_root() / "materials/lab03/workflow"
    if _workflow_matches(path, "contigs.fasta"):
        destination = Path(outdir).resolve()
        safe_output(destination)
        show(["Verifica del FASTA", "Preparazione delle metriche dei tre contig", "Scrittura del report"], duration)
        destination.mkdir()
        for name in ["report.tsv", "report.html", "provenance.json"]:
            shutil.copy2(workflow / name, destination / name)
        print(f"Completato. Report: {destination / 'report.html'}")
        return
    demo_contigs = _matches(path, _lab03_demo_dir() / "contigs.fasta")
    if demo_contigs:
        raise ValidationError("Il vecchio FASTA di formato non descrive gli isolati del caso. Usa materials/lab03/workflow/demo_R1.fastq e demo_R2.fastq per l'attività aggiornata.")
    else:
        manifest = project_root() / "ecoli_outbreak/classroom_data/lab03_read_manifest.json"
        if not manifest.is_file():
            raise ValidationError("unsupported FASTA; use the contigs.fasta from the classroom SPAdes replay")
        samples = json.loads(manifest.read_text())["samples"].values()
        if not any(_matches(path, project_root() / sample["assembly_source"]) for sample in samples):
            raise ValidationError("unsupported assembly; use classroom SPAdes contigs.fasta")
        source = project_root() / "ecoli_outbreak/epidemiology_extended/quast/report.tsv"

    validate_file(source, None)
    destination = Path(outdir).resolve()
    safe_output(destination)
    show(["Checking FASTA", "Writing prepared comparison"], duration)
    destination.mkdir()
    report = destination / "report.tsv"
    if demo_contigs:
        with source.open(newline="") as table, report.open("w", newline="") as handle:
            csv.writer(handle, delimiter="\t", lineterminator="\n").writerows(csv.reader(table))
        print("[replay] The comparison is the prepared classroom case table.")
    else:
        shutil.copy2(source, report)
    print(f"[replay] Completed QUAST; wrote {report}")
