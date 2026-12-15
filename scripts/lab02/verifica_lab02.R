#!/usr/bin/env Rscript
# Esegue la traccia in una cartella temporanea senza toccare i risultati degli studenti.
verifica <- function() {
  root <- getwd()
  tmp <- tempfile("lab02-")
  dir.create(tmp)
  inputs <- c("materials", "data-curation")
  stopifnot(all(file.symlink(file.path(root, inputs), file.path(tmp, inputs))))
  on.exit(setwd(root))
  setwd(tmp)
  source("materials/lab02/tutorial_completo.R", local = TRUE)
  stopifnot(nsamples(ps) == 17, ntaxa(ps) == 1312, nsamples(ps_alpha) == 15,
            ntaxa(ps_alpha) == 1222, ntaxa(ps_clean) == 1219,
            alpha["sa1", "Observed"] == 406,
            all(abs(colSums(genus_matrix) - 100) < 1e-8),
            all(abs(sample_sums(ps_relative) - 100) < 1e-8),
            all(diag(distanze) == 0), isSymmetric(distanze),
            abs(distanze["sa1", "sa2"] - 0.858696) < 1e-6,
            abs(distanze["sa2", "sa3"] - 0.375148) < 1e-6,
            identical(rownames(otu.ord$vectors), rownames(distanze)),
            nrow(biogeografia) == 30, nrow(riepilogo) == 6)
  # Verifica indipendente della chiamata originale su CSS, ammettendo assi riflessi.
  ref <- ordinate(ps_css, "PCoA", distance = "bray")
  stopifnot(isTRUE(all.equal(abs(ref$vectors[, 1:2]), abs(otu.ord$vectors[, 1:2]))))
  png <- list.files(cartella_risultati, pattern = "[.]png$")
  stopifnot(length(png) == 11L, all(file.size(file.path(cartella_risultati, png)) > 0),
            all(file.exists(file.path(root, "figures/biostatistica", png))))
  message("OK: 15 campioni, ricchezza, composizione, Bray-Curtis e PCoA CSS, biogeografia, 11 PNG.")
}
verifica()
