from __future__ import annotations
import argparse
argparse._ = lambda text: {
    "usage: ": "sintassi: ",
    "options": "argomenti",
    "show this help message and exit": "mostra questo aiuto ed esce",
    "show program's version number and exit": "mostra la versione ed esce",
    "required": "obbligatorio",
}.get(text, text)

import os
import sys
from pathlib import Path
from .commands import replay, lab03_spades, lab03_quast
from .case_panel import run as run_case_panel
from .validation import ValidationError

COMMANDS = {
 "fastp": ("Calcola il riepilogo di trimming e filtraggio delle reads paired-end del pannello LAB03.", None, "-o", None),
 "gtdbtk": ("Consulta la classificazione tassonomica associata agli assemblaggi LAB03.", None, "--out_dir", None),
 "iqtree2": ("Analizza un allineamento e produce un albero filogenetico.", "-s", "--prefix", "-m"),
 "run_gubbins.py": ("Individua regioni candidate alla ricombinazione in un allineamento.", "-f", "--prefix", None),
 "abricate": ("Confronta un assemblaggio con il database indicato.", None, "--outdir", "--db"),
 "spades.py": ("Assembla la coppia di reads filtrate R1/R2 di un isolato.", "-1 e -2", "-o", None),
 "quast.py": ("Riassume le metriche degli assemblaggi FASTA forniti.", None, "-o", None),
 "mlst": ("Consulta i risultati di tipizzazione MLST del pannello di genomi.", None, "-o", None),
 "snp-finder": ("Consulta la matrice delle distanze core-SNP del pannello.", None, "-o", None),
 "phylo-finder": ("Verifica la matrice e restituisce i due alberi Newick del fascicolo.", None, "-o", None),
}

VERSIONS = {"fastp": "classroom-1.0", "gtdbtk": "classroom-1.0", "iqtree2": "2.2.2", "run_gubbins.py": "3.3.5", "abricate": "1.0.1",
            "spades.py": "3.15.5", "quast.py": "5.2.0", "mlst": "2.23.0",
            "snp-finder": "1.4.2", "phylo-finder": "1.2.0"}

EPILOGS = {
    "fastp": "Input: cartella paired FASTQ con una coppia R1/R2 per campione. Output: FASTQ filtrati R1/R2 e riepilogo.csv nella cartella -o.",
    "spades.py": "Input: due FASTQ filtrati, R1 e R2, dello stesso isolato. Output: contigs.fasta.gz nella cartella dell’isolato indicata da -o.",
    "quast.py": "Input: uno o più file FASTA. Output: case_quast_summary.csv nella cartella -o, con metriche per isolato.",
    "gtdbtk": "Input: cartella degli assemblaggi indicata da --genome_dir. Output: case_taxonomy.tsv nella cartella --out_dir.",
    "mlst": "Input: cartella contenente i FASTA degli assemblaggi. Output: case_mlst_summary.csv nella cartella -o.",
    "snp-finder": "Input: cartella contenente i FASTA degli assemblaggi. Output: case_snp_distances.csv nella cartella -o.",
    "phylo-finder": "Input: case_snp_distances.csv prodotto da snp-finder. Output: case_tree_original.nwk e case_tree_filtered.nwk nella cartella -o.",
}

def parser(name: str) -> argparse.ArgumentParser:
    if name not in COMMANDS:
        raise ValidationError(f"unknown replay command {name!r}; supported: {', '.join(COMMANDS)}")
    description, infile, output, parameter = COMMANDS[name]
    p = argparse.ArgumentParser(prog=name, description=description, epilog=EPILOGS.get(name))
    p.add_argument("--version", action="version", version=f"{name} {VERSIONS[name]}")
    if name == "iqtree2":
        p.add_argument("-s", required=True, metavar="ALIGNMENT")
        p.add_argument("--prefix", required=True, metavar="DIR")
        p.add_argument("-m", required=True)
        p.add_argument("-B", type=int, default=None)
        p.add_argument("-T", default=None)
    elif name == "run_gubbins.py":
        p.add_argument("-f", required=True, metavar="ALIGNMENT")
        p.add_argument("--prefix", required=True, metavar="DIR")
    elif name == "abricate":
        p.add_argument("--db", required=True)
        p.add_argument("--outdir", required=True, metavar="DIR")
        p.add_argument("fasta", metavar="FASTA")
    elif name == "fastp":
        p.add_argument("-i", dest="panel", required=True, help="cartella con coppie FASTQ R1/R2 dei dieci campioni")
        p.add_argument("-o", required=True, help="cartella di output per i FASTQ filtrati e riepilogo.csv")
    elif name == "spades.py":
        p.add_argument("-1", dest="r1", required=True, help="FASTQ filtrato R1")
        p.add_argument("-2", dest="r2", required=True, help="FASTQ filtrato R2 della stessa coppia")
        p.add_argument("-o", required=True, help="cartella comune degli assemblaggi")
    elif name == "quast.py":
        p.add_argument("-o", "--output-dir", required=True, help="cartella in cui salvare case_quast_summary.csv")
        p.add_argument("contigs", nargs="+", metavar="ASSEMBLY", help="uno o più file FASTA di assemblaggio")
    elif name == "gtdbtk":
        sub = p.add_subparsers(dest="workflow", required=True)
        classify = sub.add_parser("classify_wf", help="Consulta il pannello e scrive case_taxonomy.tsv", epilog=EPILOGS["gtdbtk"])
        classify.add_argument("--genome_dir", dest="input_dir", required=True, help="cartella degli assemblaggi FASTA LAB03")
        classify.add_argument("--out_dir", dest="output_dir", required=True, help="cartella in cui scrivere il report tassonomico")
    elif name == "mlst":
        p.add_argument("-i", "--input-dir", required=True, help="cartella contenente i FASTA degli assemblaggi")
        p.add_argument("-o", "--output-dir", required=True, help="cartella in cui scrivere case_mlst_summary.csv")
    elif name == "snp-finder":
        p.add_argument("-i", "--input-dir", required=True, help="cartella contenente i FASTA degli assemblaggi")
        p.add_argument("-o", "--output-dir", required=True, help="cartella in cui scrivere case_snp_distances.csv")
    elif name == "phylo-finder":
        p.add_argument("-i", "--input", required=True, help="matrice case_snp_distances.csv prodotta da snp-finder")
        p.add_argument("-o", "--output-dir", required=True, help="cartella in cui scrivere i due alberi Newick")
    else: raise ValidationError(f"unknown classroom command: {name}")
    return p

def main(argv: list[str] | None = None, command: str | None = None) -> int:
    command = command or sys.argv[0].split("/")[-1]
    try:
        ns = parser(command).parse_args(argv)
        default_duration = "2" if command == "spades.py" else "35"
        duration = float(os.environ.get("CLASSROOM_REPLAY_DURATION", default_duration))
        if command == "iqtree2":
            replay("iqtree2", ns.s, ns.prefix, {"model": ns.m, "bootstrap": ns.B, "threads": ns.T}, duration)
        elif command == "run_gubbins.py":
            replay("gubbins", ns.f, ns.prefix, {}, duration)
        elif command == "abricate":
            replay("abricate_vfdb", ns.fasta, ns.outdir, {"database": ns.db}, duration)
        elif command == "fastp":
            from .trim_cards import run
            run(command, ns.panel, ns.o, duration)
        elif command == "spades.py":
            if Path(ns.r1).parent.name == "trim":
                from .case_panel import assemble_one
                assemble_one(ns.r1, ns.r2, Path(ns.o), duration)
            else:
                lab03_spades(ns.r1, ns.r2, ns.o, duration)
        elif command == "quast.py":
            if len(ns.contigs) == 1 and Path(ns.contigs[0]).is_dir():
                run_case_panel("quast", [Path(ns.contigs[0])], Path(ns.output_dir), duration)
            elif len(ns.contigs) == 1:
                lab03_quast(ns.contigs[0], ns.output_dir, duration)
            else:
                run_case_panel("quast", [Path(p) for p in ns.contigs], Path(ns.output_dir), duration)
        elif command in ("mlst", "gtdbtk"):
            run_case_panel(command, [Path(ns.input_dir)], Path(ns.output_dir), duration)
        elif command == "snp-finder":
            run_case_panel("snp-finder", [Path(ns.input_dir)], Path(ns.output_dir), duration)
        elif command == "phylo-finder":
            run_case_panel("phylo-finder", [Path(ns.input)], Path(ns.output_dir), duration)
        else:
            raise ValidationError(f"unknown classroom command: {command}")
        return 0
    except (ValidationError, ValueError, OSError) as error:
        print(f"{command}: error: {error}", file=sys.stderr)
        return 2

if __name__ == "__main__":
    raise SystemExit(main())
