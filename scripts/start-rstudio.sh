#!/usr/bin/env bash
# Open the course project with the R in the already active classroom environment.
set -euo pipefail
project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ -z "${CONDA_PREFIX:-}" || ! -x "$CONDA_PREFIX/bin/R" ]]; then
  printf '%s\n' 'Attiva prima l’ambiente: conda activate micromol-aula' >&2
  exit 2
fi
if ! command -v rstudio >/dev/null; then
  printf '%s\n' 'RStudio Desktop non è disponibile. Chiedi al docente di verificare la postazione.' >&2
  exit 2
fi
export RSTUDIO_WHICH_R="$CONDA_PREFIX/bin/R"
exec rstudio "$project_root/Microbiologia_Molecolare.Rproj"
