#!/usr/bin/env python3
"""Create a tiny, non-biological file-format exercise, separate from the case.

No organism sequence is used. Reads are sampled from three deterministic random
strings. The classroom SPAdes interface copies the known strings: it does not
infer them from reads. This is a workflow exercise, not an assembly benchmark.
"""
from pathlib import Path
import hashlib
import html
import json
import random

ROOT = Path(__file__).resolve().parents[2]
DEST = ROOT / "materials/lab03/workflow"


def build():
    DEST.mkdir(parents=True, exist_ok=True)
    rng = random.Random(20261203)
    contigs = {f"demo_contig_{i}": "".join(rng.choices("ACGT", k=length))
               for i, length in enumerate([1200, 800, 600], 1)}
    fasta = DEST / "contigs.fasta"
    fasta.write_text("".join(f">{name}\n" + "\n".join(seq[j:j+80] for j in range(0, len(seq), 80)) + "\n"
                             for name, seq in contigs.items()))
    reads = [[], []]
    for ci, seq in enumerate(contigs.values(), 1):
        for i in range(60):
            start = rng.randrange(len(seq) - 249)
            fragment = seq[start:start+250]
            mate1 = fragment[:100]
            mate2 = fragment[-100:].translate(str.maketrans("ACGT", "TGCA"))[::-1]
            name = f"demo_c{ci}_{i+1:03}"
            for mate, read in enumerate([mate1, mate2], 1):
                reads[mate-1].append(f"@{name}/{mate}\n{read}\n+\n{'I'*100}\n")
    for i, records in enumerate(reads, 1):
        (DEST / f"demo_R{i}.fastq").write_text("".join(records))
    lengths = sorted(map(len, contigs.values()), reverse=True)
    total = sum(lengths)
    cumulative = 0
    for rank, length in enumerate(lengths, 1):
        cumulative += length
        if cumulative >= total/2:
            n50, l50 = length, rank
            break
    gc = round(100 * sum(s.count('G') + s.count('C') for s in contigs.values())/total, 2)
    metrics = [("Assembly", "demo"), ("# contigs (>= 0 bp)", 3), ("# contigs (>= 1000 bp)", 1),
               ("# contigs", 3), ("Largest contig", 1200), ("Total length", total),
               ("GC (%)", gc), ("N50", n50), ("L50", l50), ("# N's per 100 kbp", 0)]
    (DEST / "report.tsv").write_text("".join(f"{a}\t{b}\n" for a,b in metrics))
    rows = "".join(f"<tr><th scope='row'>{html.escape(str(a))}</th><td>{b}</td></tr>" for a,b in metrics)
    (DEST / "report.html").write_text("<!doctype html><html lang='it'><meta charset='utf-8'>"
        "<meta name='viewport' content='width=device-width, initial-scale=1'><title>Riepilogo dell'assembly demo</title>"
        "<style>body{font:18px system-ui;max-width:48rem;margin:3rem auto;padding:0 1rem;color:#173248}"
        "table{border-collapse:collapse;width:100%}td,th{padding:.6rem;text-align:left;border-bottom:1px solid #ccd}"
        "p{line-height:1.55}</style><h1>Riepilogo dell'assembly demo</h1>"
        "<p>Statistiche dei tre contig in <code>contigs.fasta</code>. Tutti superano 500 bp.</p>"
        f"<table>{rows}</table><details><summary>Metodo</summary>"
        "<p>Esempio di formato del corso. Metriche di lunghezza, GC e N50 calcolate direttamente sulle sequenze "
        "artificiali, con lo script prepare_workflow_example.py. Non è stato eseguito QUAST completo.</p>"
        "</details></html>\n")
    (DEST / "provenance.json").write_text(json.dumps({
        "purpose": "non-biological workflow and file-format example", "random_seed": 20261203,
        "source": "deterministic random strings; no biological accession", "read_pairs": 180,
        "read_length": 100, "fragment_length": 250, "phred": 40,
        "contig_lengths": lengths, "N50": n50, "L50": l50, "GC_percent": gc,
        "assembly_executed": False, "full_quast_executed": False,
        "sha256": {p.name: hashlib.sha256(p.read_bytes()).hexdigest()
                   for p in sorted(DEST.iterdir()) if p.suffix in [".fastq", ".fasta", ".tsv", ".html"]}
    }, ensure_ascii=False, indent=2) + "\n")
    print(f"Workflow example: {len(reads[0])} pairs, {total} bp, N50 {n50}, GC {gc}%")


if __name__ == "__main__":
    build()
