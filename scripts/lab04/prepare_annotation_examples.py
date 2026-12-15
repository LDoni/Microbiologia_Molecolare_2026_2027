#!/usr/bin/env python3
"""Build the fixed input/output examples for the LAB04 classroom interfaces.

The FASTAs are compact artificial format examples. Report contents come from
the existing teaching case and explicit module labels below, not from analysis
of these sequences. No external program, database or network is used.
"""
from __future__ import annotations

import csv
import hashlib
import io
import json
from pathlib import Path
import textwrap


ROOT = Path(__file__).resolve().parents[2]
CASE = ROOT / "materials/lab04/caso"
INPUTS = ROOT / "materials/lab04/genomes"
FIXTURES = ROOT / "tools/classroom-replay/fixtures/lab04"
PHAGE_IDS = ("PA", "PB", "PC")
BACTERIAL_IDS = ("B01", "B02", "B03", "B04")
SEED = "micromol-lab04-format-inputs-20261204-v1"
ANNOTATION_HEADER = ("sample_id", "feature_id", "category", "annotation")
DEFENSE_HEADER = ("isolato", "system", "status")


def sha(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def relative(path: Path) -> str:
    return path.relative_to(ROOT).as_posix()


def artificial_sequence(sample_id: str, length: int) -> str:
    """Use a hash stream so the exact bytes do not depend on RNG versions."""
    bases = "ACGT"
    chunks = []
    generated = 0
    counter = 0
    while generated < length:
        value = hashlib.sha256(f"{SEED}:{sample_id}:{counter}".encode()).digest()
        chunk = "".join(bases[(byte >> shift) & 3]
                        for byte in value for shift in (0, 2, 4, 6))
        chunks.append(chunk)
        generated += len(chunk)
        counter += 1
    return "".join(chunks)[:length]


def read_canonical(path: Path, identifier: str, expected_ids: tuple[str, ...]):
    """Retain the original header and row bytes for the per-sample CSVs."""
    raw = path.read_bytes()
    rows = list(csv.DictReader(io.StringIO(raw.decode("utf-8"))))
    lines = raw.splitlines(keepends=True)
    if len(lines) != len(rows) + 1 or any(not line.endswith(b"\n") for line in lines):
        raise ValueError(f"Expected a single-line record format with final newlines: {path}")
    if tuple(row[identifier] for row in rows) != expected_ids:
        raise ValueError(f"The canonical sample list has changed: {path}")
    return {
        row[identifier]: (row, lines[0] + line)
        for row, line in zip(rows, lines[1:])
    }


def write_table(path: Path, header, rows) -> None:
    with path.open("w", encoding="utf-8", newline="") as handle:
        writer = csv.writer(handle, delimiter="\t", lineterminator="\n")
        writer.writerow(header)
        writer.writerows(rows)


def feature_rows(sample_id: str, modules):
    return [
        (sample_id, f"{sample_id}_M{number:02d}", category, annotation)
        for number, (category, annotation) in enumerate(modules, 1)
    ]


def build_sample(sample_id: str, kind: str, canonical_row, canonical_bytes):
    folder = "phages" if kind == "phage" else "bacteria"
    length = 12000 if kind == "phage" else 24000
    input_path = INPUTS / folder / f"{sample_id}.fasta"
    prepared = FIXTURES / folder / sample_id
    input_path.parent.mkdir(parents=True, exist_ok=True)
    prepared.mkdir(parents=True, exist_ok=True)
    sequence = artificial_sequence(sample_id, length)
    input_path.write_text(f">{sample_id}\n" + "\n".join(textwrap.wrap(sequence, 80)) + "\n",
                          encoding="utf-8")

    if kind == "phage":
        status = canonical_row["modulo_lisogenia"]
        if status not in {"rilevato", "non_rilevato"}:
            raise ValueError(f"Unknown lysogeny status for {sample_id}")
        modules = [
            ("struttura", "Struttura delle particelle fagiche"),
            ("replicazione", "Replicazione del DNA"),
            ("lisi", "Lisi della cellula ospite"),
        ]
        if status == "rilevato":
            modules += [
                ("lisogenia", "Integrazione del DNA fagico"),
                ("lisogenia", "Regolazione della lisogenia"),
            ]
        write_table(prepared / "annotation.tsv", ANNOTATION_HEADER,
                    feature_rows(sample_id, modules))
        (prepared / "referto_genomi.csv").write_bytes(canonical_bytes)
        report = (
            f"Campione: {sample_id}\n"
            "Referto: annotazione funzionale del fago\n"
            "Funzioni riportate: struttura delle particelle; replicazione del DNA; lisi\n"
            f"Modulo di lisogenia: {status.replace('_', ' ')}\n"
            f"Annotazione principale: {canonical_row['annotazione_principale']}\n"
            "Dettagli: annotation.tsv\n"
            "Riepilogo: referto_genomi.csv\n"
        )
        names = ("annotation.tsv", "referto_genomi.csv", "report.txt")
    else:
        modules = [
            ("replicazione", "Replicazione del DNA"),
            ("traduzione", "Sintesi delle proteine"),
            ("metabolismo", "Funzioni del metabolismo centrale"),
        ]
        systems = []
        labels = (
            ("CRISPR_Cas", "CRISPR-Cas"),
            ("restrizione_modificazione", "restrizione-modificazione"),
        )
        for column, label in labels:
            value = canonical_row[column]
            if value not in {"0", "1"}:
                raise ValueError(f"Unknown defense status for {sample_id}: {column}")
            if value == "1":
                systems.append((sample_id, label, "rilevato"))
                modules.append(("difesa", f"Sistema {label}"))
        write_table(prepared / "annotation.tsv", ANNOTATION_HEADER,
                    feature_rows(sample_id, modules))
        write_table(prepared / "defense_systems.tsv", DEFENSE_HEADER, systems)
        (prepared / "difese_ospiti.csv").write_bytes(canonical_bytes)
        statuses = {
            label: "rilevato" if canonical_row[column] == "1" else "non rilevato"
            for column, label in labels
        }
        report = (
            f"Campione: {sample_id}\n"
            "Referto: annotazione funzionale e sistemi di difesa\n"
            "Funzioni generali riportate: replicazione; traduzione; metabolismo\n"
            f"CRISPR-Cas: {statuses['CRISPR-Cas']}\n"
            f"Restrizione-modificazione: {statuses['restrizione-modificazione']}\n"
            f"Sistemi elencati in defense_systems.tsv: {len(systems)}\n"
            "Dettagli: annotation.tsv e defense_systems.tsv\n"
            "Riepilogo: difese_ospiti.csv\n"
        )
        names = ("annotation.tsv", "defense_systems.tsv", "difese_ospiti.csv", "report.txt")
    (prepared / "report.txt").write_text(report, encoding="utf-8")
    return {
        "sample_id": sample_id,
        "kind": kind,
        "input": relative(input_path),
        "input_sha256": sha(input_path),
        "prepared_dir": relative(prepared),
        "prepared_files": {name: sha(prepared / name) for name in names},
    }


def main() -> None:
    phage_source = CASE / "referto_genomi.csv"
    bacterial_source = CASE / "difese_ospiti.csv"
    phages = read_canonical(phage_source, "fago", PHAGE_IDS)
    bacteria = read_canonical(bacterial_source, "isolato", BACTERIAL_IDS)
    samples = []
    for sample_id in PHAGE_IDS:
        samples.append(build_sample(sample_id, "phage", *phages[sample_id]))
    for sample_id in BACTERIAL_IDS:
        samples.append(build_sample(sample_id, "bacterium", *bacteria[sample_id]))
    manifest = {
        "schema_version": 1,
        "case_id": "lab04-integrated-v1",
        "mode": "classroom-prepared-results",
        "analysis_executed": False,
        "source_tables": [
            {"path": relative(path), "sha256": sha(path)}
            for path in (phage_source, bacterial_source, CASE / "phage_functional_summary.csv")
        ],
        "samples": samples,
    }
    (FIXTURES / "manifest.json").write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print("Prepared 7 fixed LAB04 input/report pairs: 3 phages and 4 bacteria.")


if __name__ == "__main__":
    main()
