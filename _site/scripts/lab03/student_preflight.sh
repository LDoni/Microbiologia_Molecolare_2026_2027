#!/usr/bin/env bash
# Check the instructor-provided classroom files.
set -u
project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$project_root" || exit 2
missing=0
for path in \
  tools/classroom-replay/fixtures/lab03/E03_R1.fq \
  tools/classroom-replay/fixtures/lab03/E03_R2.fq \
  tools/classroom-replay/fixtures/lab03/contigs.fasta \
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
