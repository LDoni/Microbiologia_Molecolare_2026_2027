"""Fixed classroom counters only. No sequence input or external software."""
import csv
import hashlib
import io
import os
from pathlib import Path

from .fixtures import project_root
from .progress import show_snakemake


def panel():
    root = project_root()
    path = Path("materials/lab03/workflow/pannello.csv")
    manifest = (root / "env/classroom-data.sha256").read_text().splitlines()
    data = (root / path).read_bytes()
    if f"{hashlib.sha256(data).hexdigest()}  {path}" not in manifest:
        raise ValueError("Pannello didattico modificato.")
    cards = {}
    report = io.StringIO()
    writer = csv.writer(report, lineterminator="\n")
    writer.writerow(["sample_id", "reads_in", "reads_removed", "reads_out",
                     "bp_in", "bp_removed", "bp_out", "reads_retained_pct", "bp_retained_pct"])
    rows = []
    for row in list(csv.reader(data.decode().splitlines()))[1:]:
        sample = row[0]
        n, kept, bp, left = map(int, row[1:])
        for mate in ("R1", "R2"):
            cards[f"{sample}_{mate}.csv"] = (
                f"sample_id,mate,reads_out,simulation\n{sample},{mate},{kept},yes\n")
        values = (sample, 2*n, 2*(n-kept), 2*kept, bp, bp-left, left,
                  f"{100*kept/n:.2f}", f"{100*left/bp:.2f}")
        writer.writerow(values)
        rows.append(values)
    cards["riepilogo.csv"] = report.getvalue()
    return cards, rows


def run(stage, folder, output, duration):
    cards, rows = panel()
    root = project_root() / "materials/lab03"
    dest = Path(output)
    if dest.exists() or dest.is_symlink():
        raise ValueError(f"{dest} esiste già. Scegli una nuova cartella.")
    if stage == "fastp":
        if Path(folder).resolve() != (root / "workflow/pannello.csv").resolve():
            raise ValueError("È ammesso solo il pannello didattico LAB03.")
        jobs = ["Verifica degli abbinamenti R1/R2", "Rimozione di adattatori e primer",
                "Rifilatura delle estremità", "Filtro delle coppie", "Riepilogo per campione"]
    else:
        for name, text in cards.items():
            f = Path(folder) / name
            if not f.is_file() or f.read_bytes() != text.encode():
                raise ValueError(f"Scheda mancante o modificata: {f}")
        genomes = root / "caso_ristorante/genomes"
        for sample, *_ in rows:
            if not (genomes / f"{sample}.fasta.gz").is_file():
                raise ValueError(f"File del fascicolo mancante per {sample}")
        jobs = [("assembly", row[0]) for row in rows]
    print("LAB03 · simulazione su dieci campioni", flush=True)
    show_snakemake(jobs, duration, stage)
    dest.mkdir(parents=True)
    if stage == "fastp":
        for name, text in cards.items():
            (dest / name).write_bytes(text.encode())
        print(f"\n{dest}/riepilogo.csv · R1 + R2")
        print("ID     reads in   scartate  mantenute       bp in   bp rimossi       bp out   % reads    % bp")
        for r in rows:
            print("{:<4} {:>10,} {:>10,} {:>10,} {:>11,} {:>12,} {:>12,} {:>9} {:>7}".format(*r))
    else:
        for sample, *_ in rows:
            name = f"{sample}.fasta.gz"
            (dest / name).symlink_to(os.path.relpath(genomes / name, dest))
        print(f"10 assembly del fascicolo disponibili in {dest}")
