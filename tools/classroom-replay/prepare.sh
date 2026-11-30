#!/usr/bin/env bash
set -euo pipefail

toolkit_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
project_dir="$(cd "$toolkit_dir/../.." && pwd)"
source "$toolkit_dir/activate.sh"

for real_tool in fastqc multiqc; do
  command -v "$real_tool" || exit 2
  "$real_tool" --version
done

shopt -s nullglob
reads=("$MICROMOL_LAB01_READS"/*.fastq.gz)
if (( ${#reads[@]} < 2 )); then
  printf 'Servono i FASTQ del test in %s\n' "$MICROMOL_LAB01_READS" >&2
  exit 2
fi

ampwrap short
bash "$project_dir/scripts/lab03/student_preflight.sh"
mkdir -p "$project_dir/results/lab01/fastqc" "$project_dir/results/lab03/fastqc"
