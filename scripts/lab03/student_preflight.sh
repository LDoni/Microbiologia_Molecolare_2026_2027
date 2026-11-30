#!/usr/bin/env bash
# Check the instructor-provided classroom files.
set -u
project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$project_root" || exit 2
missing=0
for path in \
  ecoli_outbreak/classroom_data/reads/CP008805_R1.fastq.gz \
  ecoli_outbreak/classroom_data/reads/CP008805_R2.fastq.gz \
  ecoli_outbreak/classroom_data/lab03_read_manifest.json \
  ecoli_outbreak/epidemiology_extended/quast/report.tsv \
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
  printf '%s\n' 'LAB 03: chiedi al docente il pacchetto dati per le lezioni pratiche.' >&2
  exit 2
fi
