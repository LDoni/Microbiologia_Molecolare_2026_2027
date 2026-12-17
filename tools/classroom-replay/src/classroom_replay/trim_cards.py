"""Paired FASTQ trimming and assembly handoff."""
import csv
import gzip
import hashlib
import os
import time
from pathlib import Path

from .fixtures import project_root
from .progress import capped_duration, show_snakemake


def _read_record(handle):
    lines = [handle.readline() for _ in range(4)]
    if not lines[0]:
        return None
    if any(not line for line in lines):
        raise ValueError("FASTQ incompleto: ogni read deve avere quattro righe.")
    name, sequence, plus, quality = [line.rstrip("\n") for line in lines]
    if not name.startswith("@") or not plus.startswith("+") or len(sequence) != len(quality):
        raise ValueError("Record FASTQ non valido o qualità di lunghezza diversa dalla sequenza.")
    return [name, sequence, plus, quality]


def _trim(record, qmin=20):
    name, seq, plus, quality = record
    end = len(seq)
    while end and ord(quality[end - 1]) - 33 < qmin:
        end -= 1
    return [name, seq[:end], plus, quality[:end]]


def _hash(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def _panel(root):
    rel = Path("materials/lab03/workflow/pannello.csv")
    manifest = (root / "env/classroom-data.sha256").read_text().splitlines()
    expected = f"{hashlib.sha256((root / rel).read_bytes()).hexdigest()}  {rel}"
    if expected not in manifest:
        raise ValueError("Manifest FASTQ del pannello modificato.")
    groups = {}
    with (root / rel).open(newline="") as handle:
        for row in csv.DictReader(handle):
            groups.setdefault(row["sample_id"], []).append(row)
    return groups


def run(stage, folder, output, duration):
    root = project_root()
    raw_dir = root / "materials/lab03/workflow/raw_reads"
    groups = _panel(root)
    source_dir = Path(folder).resolve()
    dest = Path(output)
    if dest.exists() or dest.is_symlink():
        raise ValueError(f"{dest} esiste già. Scegli una nuova cartella.")

    if stage == "fastp":
        if source_dir != raw_dir.resolve():
            raise ValueError("Indica la cartella paired FASTQ materials/lab03/workflow/raw_reads.")
        jobs = [("trimming", sample) for sample in groups]
        dest.mkdir(parents=True)
        report_rows = []
        delay = capped_duration(duration) / len(jobs)
        for index, (sample, batches) in enumerate(groups.items(), 1):
            r1_in = source_dir / f"{sample}_R1.fastq.gz"
            r2_in = source_dir / f"{sample}_R2.fastq.gz"
            if not r1_in.is_file() or not r2_in.is_file():
                raise ValueError(f"Manca la coppia FASTQ R1/R2 per {sample}.")
            expected_pairs = sum(int(row["pairs"]) for row in batches)
            in_reads = in_bp = out_pairs = out_bp = trimmed_bases = 0
            r1_out = dest / f"{sample}_R1.fastq.gz"
            r2_out = dest / f"{sample}_R2.fastq.gz"
            print(f"[{index}/{len(jobs)}] {sample} · {r1_in.name} + {r2_in.name}", flush=True)
            print("  Rimozione delle basi a bassa qualità dalle estremità 3′…", flush=True)
            with gzip.open(r1_in, "rt", encoding="ascii") as f1, gzip.open(r2_in, "rt", encoding="ascii") as f2, \
                 gzip.open(r1_out, "wt", encoding="ascii", newline="\n") as o1, gzip.open(r2_out, "wt", encoding="ascii", newline="\n") as o2:
                while True:
                    a, b = _read_record(f1), _read_record(f2)
                    if a is None and b is None:
                        break
                    if a is None or b is None or a[0][:-2] != b[0][:-2]:
                        raise ValueError(f"Coppie R1/R2 non corrispondenti per {sample}.")
                    in_reads += 2
                    in_bp += len(a[1]) + len(b[1])
                    ta, tb = _trim(a), _trim(b)
                    trimmed_bases += len(a[1]) + len(b[1]) - len(ta[1]) - len(tb[1])
                    if min(len(ta[1]), len(tb[1])) < 50:
                        continue
                    for record, handle in ((ta, o1), (tb, o2)):
                        handle.write("\n".join(record) + "\n")
                    out_pairs += 1
                    out_bp += len(ta[1]) + len(tb[1])
            if in_reads // 2 != expected_pairs:
                raise ValueError(f"{sample}: trovate {in_reads//2} coppie, attese {expected_pairs}.")
            time.sleep(delay)
            reads_pct = 100 * (2 * out_pairs) / in_reads
            bp_pct = 100 * out_bp / in_bp
            report_rows.append([sample, in_reads, in_reads - 2*out_pairs, 2*out_pairs,
                                in_bp, in_bp - out_bp, out_bp, f"{reads_pct:.2f}", f"{bp_pct:.2f}"])
            print(f"  Coppie filtrate: {out_pairs}/{expected_pairs}; reads mantenute {reads_pct:.2f}% · basi mantenute {bp_pct:.2f}%", flush=True)
        with (dest / "riepilogo.csv").open("w", newline="") as handle:
            writer = csv.writer(handle, lineterminator="\n")
            writer.writerow(["sample_id", "reads_in", "reads_removed", "reads_out", "bp_in", "bp_removed", "bp_out", "reads_retained_pct", "bp_retained_pct"])
            writer.writerows(report_rows)
        print(f"Report fastp: {dest}/riepilogo.csv")
        return

    genomes = root / "materials/lab03/caso_ristorante/genomes"
    jobs = []
    for sample in groups:
        r1 = source_dir / f"{sample}_R1.fastq.gz"
        r2 = source_dir / f"{sample}_R2.fastq.gz"
        if not r1.is_file() or not r2.is_file():
            raise ValueError(f"Output FASTQ filtrati mancanti per {sample}; esegui prima fastp.")
        with gzip.open(r1, "rt") as f1, gzip.open(r2, "rt") as f2:
            count1 = sum(1 for _ in f1) // 4
            count2 = sum(1 for _ in f2) // 4
        if count1 != count2 or count1 == 0:
            raise ValueError(f"FASTQ filtrati appaiati non validi per {sample}.")
        if not (genomes / f"{sample}.fasta.gz").is_file():
            raise ValueError(f"Assemblaggio di riferimento non disponibile per {sample}.")
        jobs.append(("assembly", sample))
    show_snakemake(jobs, duration, "spades.py")
    dest.mkdir(parents=True)
    for _, sample in jobs:
        name = f"{sample}.fasta.gz"
        (dest / name).symlink_to(os.path.relpath(genomes / name, dest))
    print(f"10 assemblaggi del pannello disponibili in {dest}")
