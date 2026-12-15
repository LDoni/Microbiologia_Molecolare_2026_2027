#!/usr/bin/env Rscript
# Controllo numerico del materiale didattico, da eseguire dalla radice del corso.
# Confronta le analisi in R con le tabelle congelate già distribuite agli studenti.
suppressPackageStartupMessages({library(phyloseq); library(vegan)})
source("scripts/lab02/funzioni_sea4blue.R")
ps <- readRDS("materials/Sea4Blue/phyloseq.rds")
stopifnot(nsamples(ps) == 17L, ntaxa(ps) == 1312L)
ps_counts <- conteggi_ambientali(ps)
stopifnot(nsamples(ps_counts) == 15L, ntaxa(ps_counts) == 1222L,
          sum(taxa_sums(ps_counts) == 1) == 3L,
          estimate_richness(ps_counts, measures = "Observed")["sa1", "Observed"] == 406)
# Regressione sulle tabelle storiche dopo il filtro di rarità.
ps_clean <- filtra_sea4blue(ps)
stopifnot(nsamples(ps_clean) == 15L, ntaxa(ps_clean) == 1219L)
alpha <- estimate_richness(ps_clean, measures = c("Observed", "Shannon"))
ref_alpha <- read.csv("data-curation/lab02/alpha_diversity.csv", row.names = "sample_id")
stopifnot(setequal(rownames(alpha), rownames(ref_alpha)))
ref_alpha <- ref_alpha[rownames(alpha), , drop = FALSE]
stopifnot(isTRUE(all.equal(alpha$Observed, ref_alpha$Observed, tolerance = 1e-8)))
stopifnot(isTRUE(all.equal(alpha$Shannon, ref_alpha$Shannon, tolerance = 1e-8)))
comunita <- matrice_relativa(ps_clean)
metadata <- data.frame(sample_data(ps_clean))[rownames(comunita), , drop = FALSE]
stopifnot(identical(rownames(comunita), rownames(metadata)))
bray <- vegdist(comunita, method = "bray")
d <- as.matrix(bray)
stopifnot(d["sa4", "sa6"] < d["sa4", "sa1"])
ord <- cmdscale(bray, k = 2, eig = TRUE, add = TRUE)
ref_ord <- read.csv("data-curation/lab02/pcoa_bray_coordinates.csv", row.names = "sample_id")
ref_ord <- ref_ord[rownames(ord$points), c("PCoA1", "PCoA2")]
# Confrontare distanze nel piano permette riflessioni dei segni degli assi.
stopifnot(isTRUE(all.equal(unname(as.matrix(dist(ord$points))),
                          unname(as.matrix(dist(ref_ord))), tolerance = 1e-6)))
set.seed(42)
p <- adonis2(bray ~ Zone, data = metadata, permutations = 999, by = "terms")
b <- betadisper(bray, group = metadata$Zone)
set.seed(42)
bp <- permutest(b, permutations = 999)
ref_stats <- read.csv("data-curation/lab02/analysis_summary.csv")
ref_r2 <- ref_stats$value[ref_stats$metric == "PERMANOVA_R2"]
stopifnot(abs(p$R2[1] - ref_r2) < 1e-7)
cat("[OK] Campioni, ASV, diversita alfa, ordine dei metadati, PCoA e R2.\n")
cat("PERMANOVA p:", p$`Pr(>F)`[1], "(riferimento 0.001)\n")
cat("Dispersione p:", bp$tab$`Pr(>F)`[1], "(riferimento 0.090)\n")
cat("Confrontare i p-value con il riferimento nello stesso ambiente software.\n")
print(sessionInfo())
