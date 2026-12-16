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
    # Fixed synthetic groups only. No sequence parsing or quality inference.
    groups = {}
    for row in csv.DictReader(data.decode().splitlines()):
        groups.setdefault(row["sample_id"], []).append(row)
    for sample, batches in groups.items():
        n = kept = bp = left = 0
        for batch in batches:
            count = int(batch["pairs"])
            length = int(batch["length"])
            n += count
            bp += 2 * count * length
            if batch["flag"] == "pass":
                kept += count
                left += 2 * count * (length - int(batch["end_mask"]))
        for mate in ("R1", "R2"):
            cards[f"{sample}_{mate}.csv"] = (
                f"sample_id,mate,reads_out\n{sample},{mate},{kept}\n")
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
        jobs = [("trim", row[0]) for row in rows]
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
    if stage == "fastp":
        import time
        from .progress import capped_duration
        delay = capped_duration(duration) / len(jobs)
        dest.mkdir(parents=True)
        for index, row in enumerate(rows, 1):
            sample = row[0]
            print(f"[{index}/{len(rows)}] {sample} R1 + R2 | {row[1]:,} reads", flush=True)
            print("  Trimming: rimozione degli adattatori e delle basi di bassa qualità dalle estremità delle reads…", flush=True)
            time.sleep(delay / 2)
            print("  Filtraggio delle coppie di reads e conteggio delle basi…", flush=True)
            time.sleep(delay / 2)
            for mate in ("R1", "R2"):
                name = f"{sample}_{mate}.csv"
                (dest / name).write_bytes(cards[name].encode())
            print(f"  {row[3]:,} reads ({row[7]}%) | {row[6]:,} bp ({row[8]}%)", flush=True)
        (dest / "riepilogo.csv").write_bytes(cards["riepilogo.csv"].encode())
        print(f"\n{dest}/riepilogo.csv · R1 + R2")
        print("ID     reads in   scartate  mantenute       bp in   bp rimossi       bp out   % reads    % bp")
        for r in rows:
            print("{:<4} {:>10,} {:>10,} {:>10,} {:>11,} {:>12,} {:>12,} {:>9} {:>7}".format(*r))
    else:
        show_snakemake(jobs, duration, stage)
        dest.mkdir(parents=True)
        for sample, *_ in rows:
            name = f"{sample}.fasta.gz"
            (dest / name).symlink_to(os.path.relpath(genomes / name, dest))
        print(f"10 assembly del fascicolo disponibili in {dest}")
