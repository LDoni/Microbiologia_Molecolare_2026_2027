from __future__ import annotations
import argparse
import os
import sys
from .commands import replay, lab03_spades, lab03_quast
from .validation import ValidationError

COMMANDS = {
 "iqtree2": ("Maximum-likelihood phylogenetic inference from a sequence alignment.", "-s", "--prefix", "-m"),
 "run_gubbins.py": ("Identify recombinant regions and infer a phylogeny.", "-f", "--prefix", None),
 "abricate": ("Screen a genome assembly against a sequence database.", None, "--outdir", "--db"),
 "spades.py": ("Genome assembly from paired-end reads.", None, "-o", None),
 "quast.py": ("Quality assessment of genome assemblies.", None, "-o", None),
}

VERSIONS = {"iqtree2": "2.2.2", "run_gubbins.py": "3.3.5", "abricate": "1.0.1",
            "spades.py": "3.15.5", "quast.py": "5.2.0"}

def parser(name: str) -> argparse.ArgumentParser:
    if name not in COMMANDS:
        raise ValidationError(f"unknown replay command {name!r}; supported: {', '.join(COMMANDS)}")
    description, infile, output, parameter = COMMANDS[name]
    p = argparse.ArgumentParser(prog=name, description=description)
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
    elif name == "spades.py": p.add_argument("-1", dest="r1", required=True); p.add_argument("-2", dest="r2", required=True); p.add_argument("-o", required=True)
    else: p.add_argument("-o", required=True); p.add_argument("contigs")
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
        elif command == "spades.py": lab03_spades(ns.r1, ns.r2, ns.o, duration)
        else: lab03_quast(ns.contigs, ns.o, duration)
        return 0
    except (ValidationError, ValueError, OSError) as error:
        print(f"{command}: error: {error}", file=sys.stderr)
        return 2

if __name__ == "__main__":
    raise SystemExit(main())
