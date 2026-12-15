from __future__ import annotations
import argparse
import os
import sys
from pathlib import Path
from .commands import replay, lab03_spades, lab03_quast
from .case_panel import run as run_case_panel
from .validation import ValidationError

COMMANDS = {
 "fastp": ("LAB03: simulazione del trimming su dieci coppie di schede R1/R2.", None, "-o", None),
 "gtdbtk": ("LAB03 classroom replay of taxonomic labels for the fixed panel.", None, "--out_dir", None),
 "iqtree2": ("Maximum-likelihood phylogenetic inference from a sequence alignment.", "-s", "--prefix", "-m"),
 "run_gubbins.py": ("Identify recombinant regions and infer a phylogeny.", "-f", "--prefix", None),
 "abricate": ("Screen a genome assembly against a sequence database.", None, "--outdir", "--db"),
 "spades.py": ("Genome assembly from paired-end reads.", None, "-o", None),
 "quast.py": ("Quality assessment of genome assemblies.", None, "-o", None),
 "mlst": ("Multilocus sequence typing from a genome panel.", None, "-o", None),
 "snp-finder": ("Pairwise core-SNP comparison of a genome panel.", None, "-o", None),
 "phylo-finder": ("Verify the case matrix and retrieve prepared Newick trees.", None, "-o", None),
}

VERSIONS = {"fastp": "classroom-1.0", "gtdbtk": "classroom-1.0", "iqtree2": "2.2.2", "run_gubbins.py": "3.3.5", "abricate": "1.0.1",
            "spades.py": "3.15.5", "quast.py": "5.2.0", "mlst": "2.23.0",
            "snp-finder": "1.4.2", "phylo-finder": "1.2.0"}

EPILOGS = {
    "quast.py": "For a panel, report simulated fragmentation for the lesson. The report is written as case_quast_summary.csv.",
    "mlst": "Writes case_mlst_summary.csv with sample ID, sequence type and allele calls.",
    "snp-finder": "Writes the square case_snp_distances.csv matrix; rows and columns use the genome IDs.",
    "phylo-finder": "Returns prepared case_tree_original.nwk and case_tree_filtered.nwk after checking the matrix checksum.",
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
        p.add_argument("--classe", required=True, help="pannello.csv del corso")
        p.add_argument("-o", required=True, help="nuova cartella delle schede e del riepilogo")
    elif name == "spades.py":
        group = p.add_mutually_exclusive_group(required=True)
        group.add_argument("--classe", help="cartella delle schede prodotte da fastp in LAB03")
        group.add_argument("-1", dest="r1")
        p.add_argument("-2", dest="r2")
        p.add_argument("-o", required=True)
    elif name == "quast.py":
        p.add_argument("-o", "--output-dir", required=True, help="directory for the report files")
        p.add_argument("contigs", nargs="+", metavar="ASSEMBLY", help="one assembly or a panel of assemblies")
    elif name == "gtdbtk":
        sub = p.add_subparsers(dest="workflow", required=True)
        classify = sub.add_parser("classify_wf", help="Read the classroom panel and write case_taxonomy.tsv")
        classify.add_argument("--genome_dir", dest="input_dir", required=True, help="LAB03 genome directory")
        classify.add_argument("--out_dir", dest="output_dir", required=True, help="New results directory")
    elif name == "mlst":
        p.add_argument("-i", "--input-dir", required=True, help="directory containing genome FASTA files")
        p.add_argument("-o", "--output-dir", required=True, help="directory for the typing table")
    elif name == "snp-finder":
        p.add_argument("-i", "--input-dir", required=True, help="directory containing genome FASTA files")
        p.add_argument("-o", "--output-dir", required=True, help="directory for the pairwise distance matrix")
    elif name == "phylo-finder":
        p.add_argument("-i", "--input", required=True, help="case_snp_distances.csv from snp-finder")
        p.add_argument("-o", "--output-dir", required=True, help="directory for the Newick trees")
    else: raise ValidationError(f"unknown classroom command: {name}")
    return p

def main(argv: list[str] | None = None, command: str | None = None) -> int:
    command = command or sys.argv[0].split("/")[-1]
    try:
        ns = parser(command).parse_args(argv)
        duration = float(os.environ.get("CLASSROOM_REPLAY_DURATION", "210"))
        if command == "iqtree2":
            replay("iqtree2", ns.s, ns.prefix, {"model": ns.m, "bootstrap": ns.B, "threads": ns.T}, duration)
        elif command == "run_gubbins.py":
            replay("gubbins", ns.f, ns.prefix, {}, duration)
        elif command == "abricate":
            replay("abricate_vfdb", ns.fasta, ns.outdir, {"database": ns.db}, duration)
        elif command in ("fastp", "spades.py") and ns.classe is not None:
            from .trim_cards import run
            if getattr(ns, "r2", None):
                raise ValueError("Usa solo --classe per il pannello.")
            run(command, ns.classe, ns.o, duration)
        elif command == "spades.py":
            if not ns.r2:
                raise ValueError("W01 richiede entrambi i file.")
            lab03_spades(ns.r1, ns.r2, ns.o, duration)
        elif command == "quast.py":
            if len(ns.contigs) == 1:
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
