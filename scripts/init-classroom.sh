#!/usr/bin/env bash
# Prepare one student's checkout after activating the classroom environment.
set -uo pipefail

headless=false
case "${1:-}" in
  '') ;;
  --headless) headless=true ;;
  -h|--help)
    printf '%s\n' 'Usage: bash scripts/init-classroom.sh [--headless]' \
      'Activate micromol-aula first. Use --headless for a command-line smoke test.'
    exit 0 ;;
  *) printf 'Unknown argument: %s\n' "$1" >&2; exit 2 ;;
esac
if (( $# > 1 )); then
  printf '%s\n' 'Usage: bash scripts/init-classroom.sh [--headless]' >&2
  exit 2
fi

project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" || exit 2
cd "$project_root" || exit 2
failed=0
fail() {
  printf '[ERROR] %s\n' "$*" >&2
  failed=1
}

source tools/classroom-replay/activate.sh || exit 2

if command -v man >/dev/null; then
  for tool in fastqc multiqc ampwrap spades.py quast.py gtdbtk mlst VF-Annotator snp-finder phylo-finder phage-annotate defense-scan; do
    man -w "$tool" >/dev/null 2>&1 || fail "Manuale man assente per $tool."
  done
else
  fail "Installare il lettore di manuali man (man-db) sulla postazione."
fi

if [[ -z "${CONDA_PREFIX:-}" || ! -d "$CONDA_PREFIX/conda-meta" ]]; then
  fail 'Activate the classroom Conda environment from env/practical-classes.yml.'
else
  printf '[OK] Conda environment: %s\n' "$CONDA_PREFIX"
  for tool in python fastqc multiqc Rscript; do
    executable="$(type -P "$tool")"
    if [[ "$executable" == "$CONDA_PREFIX"/bin/* ]] && "$executable" --version 2>&1; then
      printf '[OK] %s from Conda\n' "$tool"
    else
      fail "$tool is missing from the active environment or failed its version check."
    fi
  done

  if [[ "$(type -P Rscript)" == "$CONDA_PREFIX"/bin/* ]]; then
    Rscript --vanilla - <<'RSCRIPT' || fail 'Install the required R packages from env/practical-classes.yml.'
packages <- c("phyloseq", "vegan", "ggplot2", "pheatmap", "dplyr", "readr", "maps", "ggrepel",
              "ggside", "metagenomeSeq", "plyr", "reshape2")
available <- vapply(packages, requireNamespace, logical(1), quietly = TRUE)
if (!all(available)) {
    stop("Missing or unusable R packages: ", paste(packages[!available], collapse = ", "))
}
cat("[OK] R packages verified\n")
RSCRIPT
  fi
fi

if ! command -v rstudio >/dev/null; then
  if $headless; then
    printf '%s\n' '[NOTE] RStudio Desktop is unavailable. CLI checks only.'
  else
    fail 'RStudio Desktop is missing. Install it on this classroom PC.'
  fi
else
  printf '[OK] RStudio: %s\n' "$(command -v rstudio)"
fi

replay_bin="$project_root/tools/classroom-replay/student-bin"
for tool in ampwrap spades.py quast.py gtdbtk mlst VF-Annotator snp-finder phylo-finder phage-annotate defense-scan; do
  if [[ "$(type -P "$tool")" != "$replay_bin/$tool" ]]; then
    fail "Expected the classroom replay for $tool under $replay_bin."
    continue
  fi
  case "$tool" in
    ampwrap) ampwrap short || fail 'AmpWrap could not locate its prepared outputs.' ;;
    *) "$tool" --version || fail "$tool could not start." ;;
  esac
done

if sha256sum --strict --quiet --check env/classroom-data.sha256; then
  printf '%s\n' '[OK] LAB 01–04 data and prepared outputs match their SHA-256 manifest.'
else
  fail 'Classroom files are missing or differ from the SHA-256 manifest.'
fi
if [[ "$MICROMOL_LAB01_READS" != "$project_root/raw_fastqc" ]]; then
  for read in raw_fastqc/*.fastq.gz; do
    if ! cmp -s -- "$read" "$MICROMOL_LAB01_READS/${read##*/}"; then
      fail "LAB 01 override is missing or differs from the bundled read: ${read##*/}"
    fi
  done
fi
if [[ ! -s scripts/lab02/analyze_lab02.R || ! -s materials/lab02/tutorial_completo.R ||
      ! -s scripts/lab02/biostatistics_helpers.R ]]; then
  fail 'One or more LAB 02 R scripts are missing.'
fi

for path in Microbiologia_Molecolare.Rproj scripts/start-rstudio.sh \
  materials/lab01/scheda_lavoro.md data-curation/lab02/sequencing_depth.csv \
  scripts/lab02/funzioni_sea4blue.R scripts/lab02/verifica_lab02.R \
  materials/lab03/registro_campioni.csv materials/lab03/analisi_guidata.R materials/lab03/vf_didattica.csv \
  materials/lab03/caso_ristorante/genome_manifest.json \
  materials/lab03/caso_ristorante/genomes/P01.fasta.gz \
  materials/lab03/caso_ristorante/genomes/P02.fasta.gz \
  materials/lab03/caso_ristorante/genomes/F01.fasta.gz \
  materials/lab03/caso_ristorante/genomes/F02.fasta.gz \
  materials/lab03/caso_ristorante/genomes/E01.fasta.gz \
  materials/lab03/caso_ristorante/genomes/E02.fasta.gz \
  materials/lab03/caso_ristorante/genomes/E03.fasta.gz \
  materials/lab03/caso_ristorante/genomes/C01.fasta.gz \
  materials/lab03/caso_ristorante/genomes/C02.fasta.gz \
  materials/lab03/caso_ristorante/genomes/C03.fasta.gz \
  tools/classroom-replay/src/classroom_replay/case_panel.py \
  downloads/lab03/case_quast_classroom.csv downloads/lab03/case_taxonomy.tsv \
  tools/classroom-replay/student-bin/gtdbtk tools/classroom-replay/student-bin/VF-Annotator materials/lab03/matrice_snp.R \
  tools/classroom-replay/student-bin/mlst tools/classroom-replay/student-bin/snp-finder \
  tools/classroom-replay/student-bin/phylo-finder \
  materials/lab03/workflow/W01_R1.fastq materials/lab03/workflow/W01_R2.fastq \
  materials/lab04/phage_screening.csv materials/lab04/lab04_guidato.R materials/lab04/verifica_lab04.R \
  materials/lab04/scheda_caso.md materials/lab04/caso/placche_B01.csv \
  materials/lab04/caso/phage_functional_summary.csv materials/lab04/caso/referto_genomi.csv materials/lab04/caso/risposte_ospiti.csv \
  materials/lab04/caso/difese_ospiti.csv materials/lab04/caso/PROVENIENZA.md \
  tools/classroom-replay/fixtures/lab04/manifest.json \
  materials/lab04/genomes/phages/PA.fasta materials/lab04/genomes/phages/PB.fasta \
  materials/lab04/genomes/phages/PC.fasta materials/lab04/genomes/bacteria/B01.fasta \
  materials/lab04/genomes/bacteria/B02.fasta materials/lab04/genomes/bacteria/B03.fasta \
  materials/lab04/genomes/bacteria/B04.fasta; do
  [[ -s "$path" ]] || fail "Materiale della revisione italiana assente: $path"
done

for directory in results/lab01/fastqc results/lab01/multiqc results/lab02 \
  results/lab03 results/lab03/fastqc results/lab03/multiqc results/lab04; do
  if mkdir -p -- "$directory" && probe="$(mktemp "$directory/.classroom-write.XXXXXXXX")"; then
    rm -- "$probe" || fail "Could not remove the write test in $directory."
    printf '[OK] Writable: %s\n' "$directory"
  else
    fail "Cannot write to $directory. Run setup with the student's account in a writable clone."
  fi
done

for directory in results/lab01/ampwrap results/lab03/assembly results/lab03/workflow_quast \
  results/lab03/quast results/lab03/taxonomy results/lab03/mlst results/lab03/virulence results/lab03/snp results/lab03/tree \
  results/lab04/annotazione_fagi results/lab04/annotazione_batteri; do
  if [[ -e "$directory" ]]; then
    printf '[NOTE] %s already exists. Choose a new output directory to repeat this replay.\n' "$directory"
  fi
done

if (( failed )); then
  printf '%s\n' 'Classroom setup checks failed.' >&2
  exit 1
fi
printf '%s\n' 'Classroom setup checks passed.'
