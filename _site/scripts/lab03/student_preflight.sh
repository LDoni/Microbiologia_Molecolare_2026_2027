#!/usr/bin/env bash
# Student-side preflight: checks only, no downloads and no software execution.
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT" || exit 2
printf '%s\n' 'LAB 03: checking local classroom resources'
missing=0
for path in \
  "ecoli_outbreak/classroom_data/reads/CP008805_R1.fastq.gz" \
  "ecoli_outbreak/classroom_data/reads/CP008805_R2.fastq.gz" \
  "tools/classroom-replay/activate.sh"; do
  if [ -f "$path" ]; then
    printf '[OK] %s\n' "$path"
  else
    printf '[MISSING] %s\n' "$path"
    missing=1
  fi
done
for path in \
  'downloads/lab03/case_samples.csv' \
  'downloads/lab03/case_snp_distances.csv'; do
  if [ -f "$path" ]; then printf '[OK] %s\n' "$path"; else printf '[MISSING] %s\n' "$path"; missing=1; fi
done
if [ "$missing" -ne 0 ]; then
  printf '%s\n' 'Classroom input/replay package is missing or incomplete.'
  printf '%s\n' 'Public-site reports remain available; request the local teaching package from the instructor.'
  exit 2
fi
printf '%s\n' 'Inputs available. Activate the classroom replay only for LAB 03.'
