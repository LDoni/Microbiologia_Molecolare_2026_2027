#!/usr/bin/env bash
# Check the instructor-provided classroom files.
set -u
project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$project_root" || exit 2
missing=0
for path in \
  materials/lab03/workflow/pannello.csv materials/lab03/workflow/raw_reads/P01_R1.fastq.gz \
  materials/lab03/workflow/raw_reads/P01_R2.fastq.gz tools/classroom-replay/student-bin/fastp \
  materials/lab03/workflow/W01_R1.fastq \
  materials/lab03/workflow/W01_R2.fastq \
  materials/lab03/workflow/contigs.fasta \
  materials/lab03/workflow/report.tsv \
  materials/lab03/registro_campioni.csv \
  materials/lab03/analisi_guidata.R materials/lab03/vf_didattica.csv \
  downloads/lab03/case_quast_classroom.csv downloads/lab03/case_taxonomy.tsv \
  tools/classroom-replay/student-bin/gtdbtk tools/classroom-replay/student-bin/VF-Annotator \
  downloads/lab03/case_quast_summary.csv \
  tools/classroom-replay/activate.sh \
  downloads/lab03/case_samples.csv \
  downloads/lab03/case_snp_distances.csv; do
  if [[ -s "$path" ]]; then
    printf '[OK] %s\n' "$path"
  else
    printf '[MISSING] %s\n' "$path" >&2
    missing=1
  fi
done
if (( missing )); then
  printf '%s\n' 'LAB 03: mancano uno o più file del pacchetto d’aula.' >&2
  exit 2
fi
