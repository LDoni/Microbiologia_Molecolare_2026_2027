from __future__ import annotations
import shutil
import json
from pathlib import Path
from .fixtures import load_manifest, project_root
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
    data=json.loads((project_root()/"ecoli_outbreak/classroom_data/lab03_read_manifest.json").read_text())
    for sample, entry in data["samples"].items():
        reads=entry["reads"]
        if Path(r1).is_file() and Path(r2).is_file() and digest(Path(r1))==reads[0]["sha256"] and digest(Path(r2))==reads[1]["sha256"]: return sample,entry
    raise ValidationError("unsupported read pair; use matching supplied LAB03 R1/R2 files")

def lab03_fastqc(reads, outdir, duration):
    if len(reads)!=2: raise ValidationError("FastQC replay requires exactly one R1/R2 pair")
    sample,_=_pair(*reads); d=Path(outdir).resolve(); safe_output(d); show(["Reading FASTQ files","Checking paired-read format","Preparing QC report","Writing output"],duration); d.mkdir()
    (d/f"{sample}_fastqc.html").write_text(f"<html><body><h1>FastQC: {sample}</h1><p>Prepared classroom replay. Synthetic FASTQ syntax fixture; not sequencing data.</p></body></html>\n")
    print(f"[replay] Completed FastQC; wrote {d}")

def lab03_spades(r1,r2,outdir,duration):
    sample,e=_pair(r1,r2); d=Path(outdir).resolve(); safe_output(d); show(["Reading paired FASTQ files","Checking library options","Preparing validated assembly","Writing contigs"],duration); d.mkdir(); src=project_root()/e["assembly_source"]
    shutil.copy2(src,d/"contigs.fasta"); shutil.copy2(src,d/"scaffolds.fasta"); (d/"spades.log").write_text(f"Classroom replay copied validated assembly for {sample}; no computation run.\n"); print(f"[replay] Completed SPAdes; wrote {d}")

def lab03_quast(contigs,outdir,duration):
    p=Path(contigs); data=json.loads((project_root()/"ecoli_outbreak/classroom_data/lab03_read_manifest.json").read_text()); valid=p.is_file() and any(digest(p)==digest(project_root()/e["assembly_source"]) for e in data["samples"].values())
    if not valid: raise ValidationError("unsupported assembly; use classroom SPAdes contigs.fasta")
    d=Path(outdir).resolve(); safe_output(d); show(["Reading assembly","Checking contig format","Preparing QUAST statistics","Writing report"],duration); d.mkdir(); shutil.copy2(project_root()/"ecoli_outbreak/epidemiology_extended/quast/report.tsv",d/"report.tsv"); print(f"[replay] Completed QUAST; wrote {d/'report.tsv'}")
