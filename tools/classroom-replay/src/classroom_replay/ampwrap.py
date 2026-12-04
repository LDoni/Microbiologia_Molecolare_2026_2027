"""Copy the frozen teaching results, never run or impersonate a new analysis."""
from __future__ import annotations

import argparse
import json
import math
import os
from pathlib import Path
import shutil
import sys
import time

from .fixtures import project_root
from .validation import ValidationError, digest, safe_output


def main(argv=None):
    args = list(sys.argv[1:] if argv is None else argv)
    if args in ([], ["-h"], ["--help"], ["short", "-h"], ["short", "--help"]):
        # Offline CLI reference from LDoni/AmpWrap 5721ff3, with portable default paths.
        workflow = "short" if args[:1] == ["short"] else "main"
        print(Path(__file__).with_name(f"ampwrap-{workflow}-help.txt").read_text(), end="")
        print("\nLAB 01 · Replay locale: ampwrap short -i raw_fastqc -o results/lab01/ampwrap")
        print("Opzione d’aula: ampwrap short --check. Le altre opzioni si riferiscono ad AmpWrap completo.")
        return 0
    parser = argparse.ArgumentParser(
        prog="ampwrap", description="Interfaccia d'aula AmpWrap: usa i risultati preparati del corso.")
    parser.add_argument("--version", action="version", version="AmpWrap classroom interface 2.0")
    sub = parser.add_subparsers(dest="workflow", required=True)
    short = sub.add_parser("short", help="Analisi guidata delle reads paired-end del corso.")
    short.add_argument("-i", "--input", type=Path, help="Cartella dei quattro FASTQ del LAB01.")
    short.add_argument("-o", "--output", type=Path, help="Nuova cartella in cui scrivere i risultati.")
    short.add_argument("--check", action="store_true", help="Controlla i risultati preparati, senza copiarli.")
    ns = parser.parse_args(argv)
    try:
        root = project_root()
        source = root / "short_test_output"
        names = ["final_report.txt", "ASVs_counts.tsv", "ASVs_taxonomy.tsv", "read-count-tracking.tsv"]
        for name in names:
            if not (source / "results" / name).is_file():
                raise ValidationError(f"Risultato preparato mancante: {name}")
        if ns.check or (ns.input is None and ns.output is None):
            print(f"Risultati preparati disponibili: {source / 'results'}")
            print("Per avviare l'attività: ampwrap short -i raw_fastqc -o results/lab01/ampwrap")
            return 0
        if ns.input is None or ns.output is None:
            raise ValidationError("Specifica insieme -i CARTELLA_READS e -o CARTELLA_RISULTATI.")
        source_reads = root / "raw_fastqc"
        expected = sorted(source_reads.glob("*.fastq.gz"))
        actual = sorted(ns.input.glob("*.fastq.gz"))
        if len(expected) != 4 or {p.name for p in actual} != {p.name for p in expected}:
            raise ValidationError("La cartella di input deve contenere i quattro FASTQ del LAB01.")
        frozen_hashes = {}
        for line in (root / "env/classroom-data.sha256").read_text().splitlines():
            if line.strip() and not line.startswith("#"):
                checksum, filename = line.split(maxsplit=1)
                frozen_hashes[filename.lstrip(" *")] = checksum
        hashes = {}
        for ref in expected:
            path = ns.input / ref.name
            measured = digest(path)
            expected_hash = frozen_hashes.get("raw_fastqc/" + ref.name)
            if not expected_hash or measured != expected_hash:
                raise ValidationError(f"Il contenuto di {ref.name} non coincide con i dati d'aula.")
            hashes[ref.name] = measured
        destination = ns.output.resolve()
        safe_output(destination)
        duration = float(os.environ.get("CLASSROOM_REPLAY_DURATION", "12"))
        if not math.isfinite(duration) or duration < 0 or duration > 60:
            raise ValidationError("CLASSROOM_REPLAY_DURATION deve essere un numero tra 0 e 60.")
        rules = ("input_symlink", "dada2_asv_table", "dada2_assign_taxonomy", "track_reads", "reporter")
        print("AmpWrap short | replay del run di riferimento", flush=True)
        print("Building DAG of jobs...\nJob stats:\njob                      count")
        for rule in rules:
            print(f"{rule:<25}1")
        print(f"total                    {len(rules)}", flush=True)
        for job, rule in enumerate(rules, 1):
            print(f"\nrule {rule}:\n    jobid: {job}", flush=True)
            time.sleep(duration / len(rules))
            if job < len(rules):
                print(f"{job} of {len(rules)} steps ({100 * job // len(rules)}%) done", flush=True)
        shutil.copytree(source, destination)
        (destination / "provenance.json").write_text(json.dumps({
            "mode": "prepared-results-classroom-replay", "input_sha256": hashes,
            "prepared_source": "short_test_output/results", "analysis_executed": False,
            "note": "I FASTQ usati per il QC e il report preparato hanno conteggi iniziali diversi. La ritenzione va calcolata sui raw_reads del report, non sul QC."
        }, ensure_ascii=False, indent=2) + "\n")
        print(f"{len(rules)} of {len(rules)} steps (100%) done")
        print(f"Completato. Report: {destination / 'results' / 'final_report.txt'}")
        return 0
    except (ValidationError, ValueError, OSError) as exc:
        print(f"ampwrap: {exc}", file=sys.stderr)
        return 2
