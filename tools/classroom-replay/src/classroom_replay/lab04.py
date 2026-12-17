"""Deterministic LAB04 classroom interfaces for prepared annotation reports.

No gene prediction, database search or biological sequence analysis is run.
Only inputs registered by checksum in the case manifest are accepted.
"""
from __future__ import annotations

import argparse
argparse._ = lambda text: {
    "usage: ": "sintassi: ",
    "options": "argomenti",
    "show this help message and exit": "mostra questo aiuto ed esce",
    "show program's version number and exit": "mostra la versione ed esce",
    "required": "obbligatorio",
}.get(text, text)

import contextlib
import csv
import ctypes
import errno
import hashlib
import io
import json
import math
import os
from pathlib import Path, PurePosixPath
import shutil
import sys
import tempfile

from .fixtures import project_root
from .progress import show
from .validation import ValidationError, digest

VERSION = "1.0"
PHAGE_DISPLAY = {"PA": "Fago A", "PB": "Fago B", "PC": "Fago C"}
COMMANDS = {
    "phage-annotate": {
        "kind": "phage",
        "description": "Annotazione funzionale dei fagi LAB04. I file PA, PB e PC corrispondono a Fago A, Fago B e Fago C.",
        "files": ("annotation.tsv", "referto_genomi.csv", "report.txt"),
        "stages": ("Verifica dei file FASTA", "Annotazione delle funzioni fagiche",
                   "Riepilogo dei moduli del genoma", "Scrittura dei referti"),
    },
    "defense-scan": {
        "kind": "bacterium",
        "description": "Annotazione e ricerca dei sistemi di difesa negli isolati del LAB04.",
        "files": ("annotation.tsv", "defense_systems.tsv", "difese_ospiti.csv", "report.txt"),
        "stages": ("Verifica dei file FASTA", "Annotazione delle funzioni batteriche",
                   "Ricerca dei sistemi di difesa", "Scrittura dei referti"),
    },
}


def parser(command: str) -> argparse.ArgumentParser:
    config = COMMANDS[command]
    result = argparse.ArgumentParser(prog=command, description=config["description"])
    result.add_argument("--version", action="version", version=f"{command} {VERSION}")
    result.add_argument("-i", "--input", type=Path, required=True, metavar="FASTA_O_CARTELLA",
                        help="File FASTA Fago A (PA), Fago B (PB), Fago C (PC) o cartella dei FASTA.")
    result.add_argument("-o", "--outdir", "--output", type=Path, required=True, metavar="NUOVA_CARTELLA",
                        help="Nuova cartella per annotation.tsv, referto_genomi.csv, report.txt e phage_functional_summary.csv; la cartella superiore deve esistere.")
    return result


def _text(value, label: str) -> str:
    if not isinstance(value, str) or not value:
        raise ValidationError(f"Manifest LAB04 non valido: {label}.")
    return value


def _project_path(root: Path, value, label: str) -> Path:
    raw = PurePosixPath(_text(value, label))
    if raw.is_absolute() or ".." in raw.parts:
        raise ValidationError(f"Percorso non ammesso nel manifest: {value}.")
    path = (root / raw).resolve()
    if not path.is_relative_to(root):
        raise ValidationError(f"Percorso esterno al progetto nel manifest: {value}.")
    return path


def _checksum(value, label: str) -> str:
    value = _text(value, label)
    if len(value) != 64 or any(c not in "0123456789abcdef" for c in value):
        raise ValidationError(f"Checksum non valido nel manifest: {label}.")
    return value


def _read_manifest(root: Path) -> tuple[dict, str]:
    path = root / "tools/classroom-replay/fixtures/lab04/manifest.json"
    raw = path.read_bytes()
    manifest = json.loads(raw)
    if not isinstance(manifest, dict) or manifest.get("schema_version") != 1:
        raise ValidationError("Versione del manifest LAB04 non supportata.")
    if manifest.get("analysis_executed") is not False:
        raise ValidationError("Il manifest deve identificare i risultati preparati del corso.")
    _text(manifest.get("case_id"), "case_id")
    _text(manifest.get("mode"), "mode")
    sources = manifest.get("source_tables")
    if not isinstance(sources, list) or not sources:
        raise ValidationError("Tabelle sorgenti mancanti nel manifest LAB04.")
    for source in sources:
        if not isinstance(source, dict):
            raise ValidationError("Voce source_tables non valida.")
        file = _project_path(root, source.get("path"), "source_tables.path")
        expected = _checksum(source.get("sha256"), str(file))
        if not file.is_file() or digest(file) != expected:
            raise ValidationError(f"Tabella sorgente assente o modificata: {source['path']}.")
    samples = manifest.get("samples")
    if not isinstance(samples, list) or not samples:
        raise ValidationError("Campioni assenti nel manifest LAB04.")
    ids, hashes = set(), set()
    for sample in samples:
        if not isinstance(sample, dict):
            raise ValidationError("Voce samples non valida.")
        sample_id = _text(sample.get("sample_id"), "sample_id")
        sha = _checksum(sample.get("input_sha256"), sample_id)
        if sample_id in ids or sha in hashes:
            raise ValidationError("Identificativo o checksum duplicato nel manifest LAB04.")
        if sample.get("kind") not in {"phage", "bacterium"}:
            raise ValidationError(f"Tipo di campione sconosciuto per {sample_id}.")
        _project_path(root, sample.get("input"), f"input di {sample_id}")
        ids.add(sample_id)
        hashes.add(sha)
    return manifest, hashlib.sha256(raw).hexdigest()


def _select_inputs(manifest: dict, path: Path, kind: str) -> list[tuple[dict, Path]]:
    path = path.expanduser()
    if path.is_file():
        inputs = [path]
    elif path.is_dir():
        inputs = sorted(path.iterdir(), key=lambda item: item.name)
        if not inputs or any(not item.is_file() for item in inputs):
            raise ValidationError("La cartella di input deve contenere soltanto file FASTA del pannello.")
    else:
        raise ValidationError(f"File o cartella di input non trovato: {path}.")
    by_hash = {sample["input_sha256"]: sample for sample in manifest["samples"]}
    selected = {}
    for file in inputs:
        measured = digest(file)
        sample = by_hash.get(measured)
        if sample is None:
            raise ValidationError(f"FASTA non riconosciuto o modificato: {file.name}.")
        if sample["kind"] != kind:
            raise ValidationError(f"{file.name}: tipo di genoma non accettato da questo comando.")
        sample_id = sample["sample_id"]
        if sample_id in selected:
            raise ValidationError(f"Lo stesso genoma compare più volte nell'input: {sample_id}.")
        selected[sample_id] = file.resolve()
    return [(sample, selected[sample["sample_id"]]) for sample in manifest["samples"]
            if sample["sample_id"] in selected]


def _destination(root: Path, requested: Path, input_path: Path) -> Path:
    requested = Path(os.path.abspath(os.path.expanduser(str(requested))))
    if os.path.lexists(requested):
        raise ValidationError(f"La destinazione esiste già; scegli un nuovo nome: {requested}.")
    if not requested.parent.is_dir():
        raise ValidationError(f"Crea prima la cartella superiore: {requested.parent}.")
    destination = requested.parent.resolve() / requested.name
    protected = [root / name for name in (
        "materials", "tools", "data-curation", "downloads", "figures", "raw_fastqc", "short_test_output")]
    if input_path.expanduser().is_dir():
        protected.append(input_path.expanduser().resolve())
    if any(destination.is_relative_to(path.resolve()) for path in protected):
        raise ValidationError("Scegli una cartella di output separata dai materiali e dagli input, per esempio results/lab04/.")
    return destination


def _prepared_reports(root: Path, selected: list[tuple[dict, Path]], filenames: tuple[str, ...]) -> dict[str, bytes]:
    chunks = {name: [] for name in filenames}
    fixture_root = (root / "tools/classroom-replay/fixtures/lab04").resolve()
    for sample, _ in selected:
        directory = _project_path(root, sample.get("prepared_dir"), "prepared_dir")
        if not directory.is_relative_to(fixture_root):
            raise ValidationError("Cartella dei referti esterna alle fixture LAB04.")
        checksums = sample.get("prepared_files")
        if not isinstance(checksums, dict) or set(checksums) != set(filenames):
            raise ValidationError(f"Elenco dei referti non valido per {sample['sample_id']}.")
        for name in filenames:
            file = directory / name
            data = file.read_bytes()
            expected = _checksum(checksums[name], name)
            if hashlib.sha256(data).hexdigest() != expected:
                raise ValidationError(f"Referto prestabilito modificato: {sample['sample_id']}/{name}.")
            if not data:
                raise ValidationError(f"Referto prestabilito vuoto: {sample['sample_id']}/{name}.")
            if name.endswith((".csv", ".tsv")):
                delimiter = "," if name.endswith(".csv") else "\t"
                rows = list(csv.reader(io.StringIO(data.decode("utf-8")), delimiter=delimiter, strict=True))
                if not rows or not rows[0] or any(len(row) != len(rows[0]) for row in rows):
                    raise ValidationError(f"Tabella non valida: {sample['sample_id']}/{name}.")
                expected_id = PHAGE_DISPLAY.get(sample["sample_id"], sample["sample_id"])
                if any(row[0] != expected_id for row in rows[1:]):
                    raise ValidationError(f"Identificativi inattesi nel referto {sample['sample_id']}/{name}.")
            chunks[name].append(data)
    result = {}
    for name, pieces in chunks.items():
        if len(pieces) == 1:
            result[name] = pieces[0]  # Preserve the frozen file byte-for-byte.
        elif name.endswith((".csv", ".tsv")):
            lines = [piece.splitlines(keepends=True) for piece in pieces]
            header = lines[0][0]
            if any(part[0].rstrip(b"\r\n") != header.rstrip(b"\r\n") for part in lines):
                raise ValidationError(f"Intestazioni discordanti nei referti {name}.")
            # Inputs are validated tables; normalize only the line ending at the join.
            result[name] = b"\n".join([header.rstrip(b"\r\n")] +
                [line.rstrip(b"\r\n") for part in lines for line in part[1:]]) + b"\n"
        else:
            result[name] = b"\n\n".join(piece.rstrip(b"\r\n") for piece in pieces) + b"\n"
    return result


def _publish(source: Path, destination: Path) -> None:
    """Publish the complete directory atomically without replacing a racing writer.

    Classroom PCs run Linux. renameat2 with RENAME_NOREPLACE prevents even an
    empty directory created by another process from being overwritten.
    """
    libc = ctypes.CDLL(None, use_errno=True)
    renameat2 = getattr(libc, "renameat2", None)
    if renameat2 is None:
        raise ValidationError("La pubblicazione atomica dei risultati richiede Linux con renameat2.")
    renameat2.argtypes = [ctypes.c_int, ctypes.c_char_p, ctypes.c_int, ctypes.c_char_p, ctypes.c_uint]
    renameat2.restype = ctypes.c_int
    if renameat2(-100, os.fsencode(source), -100, os.fsencode(destination), 1) != 0:
        error = ctypes.get_errno()
        if error == errno.EEXIST:
            raise ValidationError(f"La destinazione è stata creata da un altro processo: {destination}.")
        raise OSError(error, os.strerror(error), str(destination))


class _Tee:
    def __init__(self, screen, logfile):
        self.screen, self.logfile = screen, logfile

    def write(self, text):
        self.screen.write(text)
        self.logfile.write(text)
        return len(text)

    def flush(self):
        self.screen.flush()
        self.logfile.flush()


def run(command: str, input_path: Path, output_path: Path, duration: float) -> Path:
    if not math.isfinite(duration) or not 0 <= duration <= 240:
        raise ValidationError("CLASSROOM_REPLAY_DURATION must be between 0 and 240 seconds.")
    root = project_root().resolve()
    config = COMMANDS[command]
    manifest, manifest_sha = _read_manifest(root)
    selected = _select_inputs(manifest, input_path, config["kind"])
    destination = _destination(root, output_path, input_path)
    prepared = _prepared_reports(root, selected, config["files"])
    if command == "phage-annotate":
        # Profili separati dai tre preparati identificati nei FASTA.
        summary = "phage_functional_summary.csv"
        prepared[summary] = (root / "materials/lab04/caso" / summary).read_bytes()
    stage = Path(tempfile.mkdtemp(prefix=f".{destination.name}.lab04-", dir=destination.parent))
    try:
        with (stage / "run.log").open("w", encoding="utf-8") as log:
            with contextlib.redirect_stdout(_Tee(sys.stdout, log)):
                print(f"{command}: {len(selected)} file FASTA ({', '.join(PHAGE_DISPLAY.get(s['sample_id'], s['sample_id']) for s, _ in selected)})", flush=True)
                show(list(config["stages"]), duration)
                for name, data in prepared.items():
                    (stage / name).write_bytes(data)
                print("Referti pronti: " + ", ".join(prepared), flush=True)
        metadata = {
            "mode": "classroom-prepared-results",
            "analysis_executed": False,
            "tool": command,
            "tool_version": VERSION,
            "case_id": manifest["case_id"],
            "case_manifest_sha256": manifest_sha,
            "sample_ids": [sample["sample_id"] for sample, _ in selected],
            "inputs": [{"sample_id": sample["sample_id"], "path": str(file),
                        "sha256": sample["input_sha256"]} for sample, file in selected],
            "output_sha256": {name: digest(stage / name) for name in (*prepared, "run.log")},
            "requested_duration_seconds": duration,
            "note": "Referti prestabiliti del caso didattico, associati agli input tramite checksum; nessuna analisi biologica eseguita.",
        }
        if command == "phage-annotate":
            metadata["independent_example"] = {
                "file": summary, "profiles": ["Fago A", "Fago B", "Fago C"], "derived_from_inputs": False
            }
        (stage / "provenance.json").write_text(json.dumps(metadata, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        _publish(stage, destination)
    finally:
        if stage.exists():
            shutil.rmtree(stage)
    print(f"Completato. Risultati: {destination}")
    return destination


def main(argv=None, command=None) -> int:
    command = command or Path(sys.argv[0]).name
    if command not in COMMANDS:
        print("Comando LAB04 non riconosciuto.", file=sys.stderr)
        return 2
    namespace = parser(command).parse_args(argv)
    try:
        duration = float(os.environ.get("CLASSROOM_REPLAY_DURATION", "35"))
        run(command, namespace.input, namespace.outdir, duration)
        return 0
    except KeyboardInterrupt:
        print(f"\n{command}: operazione interrotta; nessun risultato parziale conservato.", file=sys.stderr)
        return 130
    except (ValidationError, ValueError, OSError, csv.Error) as error:
        print(f"{command}: {error}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
