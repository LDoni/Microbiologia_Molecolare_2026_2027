> Rapporto della versione precedente. Per le modifiche e le verifiche della revisione italiana del 3 dicembre 2026 leggere `docs/revisione_italiano_2026_12_03.md`. Questo rapporto non certifica il collaudo dei nuovi file.

# Final classroom readiness · Molecular Microbiology 2026/2027

Reviewed on 3 December 2026. Status applies to the **local release candidate**. GitHub `main` was at `980233f` and GitHub Pages at `579d3c4` during the review. The published package still needs the classroom additions. No commit, push, deployment or history rewrite was performed.

| Lesson | Status | Acceptance result | Remaining issue |
| --- | --- | --- | --- |
| LAB 01 · Linux and AmpWrap | **READY** | Full terminal sequence, four FastQC reports, one MultiQC report, AmpWrap replay and ASV tables verified. | None for the tested workflow. |
| LAB 02 · Atlantic microbiome | **READY WITH MINOR ISSUES** | Every required R block ran in a fresh session. Filtered counts, diversity, distances, ordination and tests matched the references. | Verify RStudio Desktop and its Conda R selection on a classroom PC. |
| LAB 03 · Genomic investigation | **READY** | Two FastQC reports and both replays ran from the displayed commands. QUAST reproduced all 10 reference rows. | FastQC can report a quality-encoding caution for the tiny synthetic inputs. Both HTML reports were generated. |
| LAB 04 · Phage–host interactions | **READY WITH MINOR ISSUES** | All R blocks ran and all 28 pair values matched the prepared table. Verified the new figure and the separate published example. | Verify RStudio Desktop on a classroom PC. |

## Test environment and reproducibility

I cloned the public repository into a new directory, then applied the proposed classroom files and edits there. The workflow used files intended for distribution. It did not use untracked workstation inputs. Each acceptance pass started in a fresh output directory, with earlier test outputs preserved separately. The previously provisioned isolated Conda environment was reused, with Python 3.11.18, FastQC 0.13.0, MultiQC 1.35 and R 4.5.3. RStudio Desktop was unavailable on this host. The R blocks extracted from the rendered pages ran in order under `Rscript --vanilla`. The two independent R sessions generated test PDFs.

From the root of the local classroom checkout, activate the preinstalled environment. On a headless test machine run the same check with `--headless`.

```bash
conda activate micromol-aula
bash scripts/init-classroom.sh
source tools/classroom-replay/activate.sh
```

The initialization check verified packages, all three replay executables, the FASTQ directory variable, the data checksums and write access to the results directories. The default `MICROMOL_LAB01_READS` resolved to the checkout’s `raw_fastqc/` directory. No student command depended on a workstation-specific absolute path or a dataset download. The optional reference material outside the core missions is supplementary.

## LAB 01 · Linux and AmpWrap

- Ran the terminal navigation and path exercises, then the displayed `fastqc -t 2 --outdir …`, `multiqc --no-version-check … -o …`, `ampwrap short --help` and `ampwrap short`. Followed the replay’s printed change-directory command, opened the report, and used `head` and `wc -l` on the prepared tables.
- The four bundled FASTQs produced four HTML reports and four ZIPs under `results/lab01/fastqc/`. The paired read files contained 148,934 records per mate for S1 and 189,638 per mate for S2. MultiQC wrote `results/lab01/multiqc/multiqc_report.html` and its data directory.
- The prepared `final_report.txt`, `ASVs_counts.tsv`, `ASVs_taxonomy.tsv` and `read-count-tracking.tsv` opened under `short_test_output/results/`. The count table has 1,670 ASV identifiers, with 319 observed in S1 and 1,377 in S2. The AmpWrap report lists retention of 79.1% and 75.4%. It reports its own starting counts, so the activity uses the same report for both terms of each retention calculation.
- FastQC 0.13.0 rejected the old `-o` syntax. Both student pages now use `--outdir`. The single crash course introduces the terminal, prompt, command structure, filesystem, absolute and relative paths, variables, wildcards, compressed FASTQ inspection, pipes and output redirection. The displayed blocks were also executed from a checkout path containing spaces, and the saved FASTQ list had four lines. Its filesystem image is served locally with attribution. The two QC images came directly from the tested FastQC reports. The ASV chart displays values from the prepared table. [Unix Crash Course](https://astrobiomike.github.io/unix/getting-started) · [Source image](https://astrobiomike.github.io/images/file_system_structure.png) · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)

## LAB 02 · Atlantic microbiome

- Opened `materials/Sea4Blue/phyloseq.rds`. Executed the required blocks from the first vector through the dispersion test in one session. The source object contained 17 samples and 1,312 taxa. Filtering yielded 15 samples and 1,219 taxa.
- Depth, Observed and Shannon values matched their CSVs. A direct Bray–Curtis calculation matched `vegdist` within numerical tolerance. Corrected PCoA matched the reference pairwise distances in the two plotted axes, permitting arbitrary axis signs. The numerical results were PERMANOVA R² = 0.4872053, p = 0.001, dispersion ANOVA p = 0.1087382, and dispersion permutation p = 0.090.
- The original transect, other SEA4BLUE figures and verified classroom plots displayed. The existing original SEA4BLUE chapter was marked optional. The required calculations and reference data were preserved.

## LAB 03 · Genomic investigation

- Activated the classroom environment and replays, created `results/lab03/fastqc/` and ran FastQC on the two synthetic E03 FASTQs. Each contained 12 reads. Both HTML reports and both ZIP files were generated.
- Ran `spades.py` and `quast.py` as shown on the page. The SPAdes replay wrote `results/lab03/spades/contigs.fasta`, byte-identical to the synthetic fixture. The QUAST replay wrote `results/lab03/quast/report.tsv`, which matched the 10 prepared rows. P01 and E03 measured 5,528,136 and 5,523,849 bp in the reference table, a difference of 4,287 bp, with one contig each. The replay statistics come from the case table.
- Opened the sample register, MLST and SNP tables, and the original and filtered trees. Verified the genome-length figure, SNP heatmap and phylogenetic comparison. The case narrative and original figures were preserved.

## LAB 04 · Phage–host interactions

- Ran every displayed R block on the verified matrix and read the pair and minimum-combination tables. The observed 8 × 8 subset had 12 positives, 52 negatives and zero missing values, for 18.75% positive. Each of the 28 pair calculations matched the prepared table. Eight pairs tied at the maximum coverage of 4/8, and each validated minimum full-coverage combination uses six phages.
- The existing interaction heatmap displayed, as did a new visualization of the validated pairwise coverage table. The R block now prints every tied best pair. The CRISPR-Cas mission presents an existing plaque-assay observation from Table 2 with PA14 and wild-type DMS3. The exercise keeps that result separate from the *Klebsiella* host-range matrix. [Cady et al. (2012), Table 2](https://journals.asm.org/doi/reader/tables/10.1128/jb.01184-12)

## Website and distribution

Quarto 1.11.9 rendered all ten pages without warnings in the clean test directory. The R reference guide’s already unevaluated examples now use static R code blocks so Quarto does not require the authoring-only `knitr` and `rmarkdown` packages. Chromium passed at desktop size and at 390 px, including IT/EN navigation, all four 150-minute lesson schedules, mission open/close via keyboard and click, answers and feedback, local figure paths, and no nickname, scoring, first-attempt tracking, JSON export or student sign-in. Language preference is the only persistent browser setting used by these interactions.

The published `gh-pages` snapshot contains copies of some teaching data and scripts. The tested replacement site contains the HTML pages, figures and browser assets. Its FASTQ, CSV, TSV, RDS, FASTA, ZIP, Newick, shell and R inputs are absent. They remain available in the release candidate’s classroom checkout as applicable. The candidate excludes the local Conda installation, private research inputs, intermediate runs and instructor notes from its current file tree.

| Historical location | Verified status |
| --- | --- |
| `materials/Sea4Blue/instructor_notes.md` | Historical blob `8953e836` remains reachable from published `main`. |
| `_site/downloads/Sea4Blue.zip` → `Sea4Blue/instructor_notes.md` | Both historical archives `872e81ec` and `48416956` reachable from published `main` contain the instructor note. |
| `downloads/Sea4Blue.zip` → `Sea4Blue/instructor_notes.md` | The historical upstream `gh-pages` ref in this repository has the `872e81ec` archive at this path. This path was not found in the current course’s published `gh-pages` tip. |

The historical notes require removal from reachable Git history if full-history clones must exclude instructor documents. The files are absent from the current candidate and current course Pages tip. A shallow clone of the eventual published classroom revision would provide its complete working tree while omitting prior revisions. It would leave the original public history accessible independently. History was left intact.

The release is locally verified. Before distributing it, reconcile the local package with the published commit, verify RStudio on a teaching PC and choose the intended history distribution policy.


## Beginner redesign of LAB 01 and LAB 02

The two lessons now use explanations, guided execution, independent tasks, interpretation, optional hints and expandable solutions. Each session totals 150 minutes. The times below cover hands-on work and discussion. They are teaching estimates rather than measured student completion times.

| Lesson | Allocation | Independent work that accounts for the time |
| --- | --- | --- |
| LAB 01 | 60 / 25 / 35 / 30 minutes | Navigate and inspect paired FASTQs, compile a two-sample QC comparison, reconstruct read retention with two denominators, and join and interpret three ASV records across the two samples. |
| LAB 02 | 60 / 20 / 25 / 25 / 20 minutes | Write and rerun a small R script with two plots, reconcile archive and table counts by ID, compare richness and composition, check ordination predictions against distances and interpret the two permutation tests. |

Executed every displayed core and solution code block from the rendered lesson pages in an isolated classroom checkout whose path contains a space. LAB 01 produced the two file lists, four FastQC reports and the MultiQC report, and opened the prepared AmpWrap outputs. Confirmed ASV_36 = 1,056/4, ASV_58 = 88/592 and ASV_3 = 0/10,450 for S1/S2. LAB 02 ran with `Rscript --vanilla`. Depth, richness, Shannon, and the corrected ordination matched the reference files. Bray–Curtis is 0.189 for sa4–sa6 and 0.905 for sa4–sa1, rounded. PERMANOVA and dispersion results matched the earlier acceptance test. Quarto and Chromium checked the two schedules, figures, bilingual navigation and expandable hints and solutions. LAB 03 and LAB 04 lesson files were preserved.
