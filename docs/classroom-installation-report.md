> Rapporto della versione precedente. Per le modifiche e le verifiche della revisione italiana del 3 dicembre 2026 leggere `docs/revisione_italiano_2026_12_03.md`. Questo rapporto non certifica il collaudo dei nuovi file.

# Classroom installation report

All four labs have the required student files in the staged checkout. The checkout needs the Conda environment from `env/practical-classes.yml`. LAB 02 and LAB 04 also use RStudio Desktop. The GUI was unavailable on the test machine, so the R checks were performed with `Rscript`.

## Lab inventory

| Lab | Required files in the checkout | Checks |
|---|---|---|
| 01 · Bash and AmpWrap | Four matching demo FASTQs under `raw_fastqc/`. The report, ASV counts, taxonomy and read-count tracking under `short_test_output/results/`. The AmpWrap replay at `tools/classroom-replay/student-bin/ampwrap`. | The baseline clone lacked the FASTQs and prepared results. The staged versions pass SHA-256 and gzip checks. The replay found the packaged report and tables. FastQC and MultiQC started for version checks. |
| 02 · Atlantic microbiome | `materials/Sea4Blue/` with the phyloseq object, colors, guided R script and helpers. Prepared CSVs under `data-curation/lab02/`, the companion R script under `scripts/lab02/` and the figures under `figures/lab02/`. | Inputs were already tracked. The phyloseq object opened in the new environment. The lesson and companion R scripts parsed, and the figures loaded. |
| 03 · Genomic investigation | Synthetic E03 input reads and example FASTA in `tools/classroom-replay/fixtures/lab03/`, SPAdes and QUAST replays, case CSVs and Newick trees in `downloads/lab03/`, and figures in `figures/lab03/case/`. | Already tracked. SPAdes copied the synthetic FASTA and QUAST reproduced the prepared case table. The replay TSV and the source CSV have the same records. The private outbreak data tree was absent from the test checkout. |
| 04 · Phage–host interactions | Verified matrix and prepared tables under `data-curation/lab04/`, figures under `figures/lab04/`, and an offline reading in `materials/lab04/cady-2012-reading.md`. | Matrix and tables opened, lesson R blocks parsed, and figures loaded. The local reading covers the existing PA14/DMS3 exercise. [Cady et al. primary study](https://doi.org/10.1128/JB.01184-12) |

The previous ignore rules excluded the entire `raw_fastqc/` and `short_test_output/` trees. The staged rules allow only the named classroom files. The three replay commands were already tracked.

The LAB 01 FASTQs come from the original S1/S2 classroom demo. The packaged results come from its existing AmpWrap test run. The report’s workstation-specific workflow path was replaced with the workflow name and its trailing whitespace was removed. The scientific values and three TSVs were retained as produced. The four FASTQs and other classroom inputs and prepared files are covered by `env/classroom-data.sha256`.

## Fresh-checkout verification

- Cloned GitHub `main` into an empty directory, confirmed it matched the workstation’s base commit, and overlaid the exact proposed Git tree from the index. The test checkout used only bundled fixtures and files, with no links to the original workstation’s untracked data, Conda installations or research directories. The GitHub clone will pick up these additions once the staged changes are committed and pushed.
- Installed the environment in a separate prefix. The resolved versions included Python 3.11.18, FastQC 0.13.0, MultiQC 1.35 and R 4.5.3. Initialization passed the Conda, R package, replay, 43-file checksum and writable-directory checks. A deliberately missing reading triggered an error naming the file and a nonzero exit.
- Parsed the Bash and R steps, read the local inputs, and ran the three file-only replays. FastQC and MultiQC were checked for availability and version. No new QC, assembly, metabarcoding, biostatistical or host-range analysis was run.
- Rendered the full site with Quarto 1.11.9 and passed the Chromium tests for all four lab pages. The rendered Pages tree contains figures and site assets. Its classroom FASTQs, FASTA, R objects, CSVs, Newick files, ZIPs, tools and scripts are absent. The originals remain in the checkout for the classroom.

## Size and exclusions

| Item | Size |
|---|---:|
| Original tracked tree | 12.33 MiB |
| Proposed tracked tree | About 113.34 MiB |
| Four LAB 01 compressed inputs | 100.90 MiB |
| Largest input, `S2_11_L001_R2_001.fastq.gz` | 34.55 MiB |
| Packaged AmpWrap test outputs | 158.30 KiB |
| Generated Pages files | 7.74 MiB |

The compressed student FASTQs account for almost all of the increase. The largest other blob is the site’s Mermaid asset, about 2.62 MiB. `figures/intro/Fig1.jpg` is a pre-existing, unreferenced duplicate of `figures/ampwrap/Fig1.jpg`. Git already stores the two copies as one blob. The duplicate is about 0.84 MiB in the working tree. Git LFS was unnecessary.

The staged tree excludes the local Conda installations and caches, full outbreak data, large reference databases, intermediate AmpWrap runs, instructor documents, private mappings, credentials and student results. The standard classroom output tree is `results/`, which remains ignored.

## Remaining checks and history

- Verify RStudio Desktop on one classroom computer and confirm its Console uses the classroom Conda R. Both R-based labs have their files and packages in the tested setup.
- A full-history clone still contains instructor notes from an older public revision. The test clone could recover the historical `materials/Sea4Blue/instructor_notes.md` and the copy inside the old `downloads/Sea4Blue.zip`. Neither is present at the staged tip or in Pages. The existing history is unchanged. The full-history distribution therefore does not meet the instructor-document exclusion until that history is addressed.

[Installation guide](../env/README_lezioni_pratiche.md)
