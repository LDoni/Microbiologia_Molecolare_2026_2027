# Funzioni di supporto per LAB02.
# source() carica le definizioni; non avvia l'intera lezione.
# Input/output e filtri corrispondono a scripts/lab02/archivio/analyze_lab02.R.

# Per la ricchezza conserviamo anche le ASV osservate una sola volta.
conteggi_ambientali <- function(ps) {
  ambientali <- phyloseq::subset_samples(ps, !is.na(Zone))
  ambientali <- phyloseq::subset_taxa(
    ambientali, (is.na(Family) | Family != "Mitochondria") &
      (is.na(Order) | Order != "Chloroplast")
  )
  phyloseq::prune_taxa(phyloseq::taxa_sums(ambientali) > 0, ambientali)
}

# Pannello di confronto: stesso ordine dei filtri dei report archiviati.
filtra_sea4blue <- function(ps) {
  ps_clean <- phyloseq::subset_taxa(
    ps,
    (is.na(Family) | Family != "Mitochondria") &
      (is.na(Order) | Order != "Chloroplast")
  )
  ps_clean <- phyloseq::prune_taxa(phyloseq::taxa_sums(ps_clean) > 1, ps_clean)
  ps_clean <- phyloseq::subset_samples(ps_clean, !is.na(Zone))
  ps_clean <- phyloseq::prune_taxa(phyloseq::taxa_sums(ps_clean) > 0, ps_clean)
  stopifnot(all(phyloseq::sample_sums(ps_clean) > 0))
  message("Campioni: ", phyloseq::nsamples(ps), " -> ", phyloseq::nsamples(ps_clean),
          "; ASV: ", phyloseq::ntaxa(ps), " -> ", phyloseq::ntaxa(ps_clean))
  ps_clean
}

matrice_relativa <- function(ps_clean) {
  m <- as(phyloseq::otu_table(ps_clean), "matrix")
  if (phyloseq::taxa_are_rows(ps_clean)) m <- t(m)
  stopifnot(all(rowSums(m) > 0))
  # Una riga per campione, una colonna per ASV; ogni riga somma a uno.
  m <- m / rowSums(m)
  stopifnot(all(abs(rowSums(m) - 1) < 1e-8))
  m
}

colori_zone <- c(ANW = "#2864b8", ANC = "#bd6b16", ANE = "#178476")

disegna_pcoa <- function(ord, metadata) {
  ids <- rownames(ord$points)
  stopifnot(all(ids %in% rownames(metadata)))
  zone <- as.character(metadata[ids, "Zone"])
  stopifnot(all(zone %in% names(colori_zone)))
  percentuali <- 100 * ord$eig[1:2] / sum(ord$eig[ord$eig > 0])
  margine <- max(diff(range(ord$points[, 2])) * .12, .02)
  plot(ord$points[, 1], ord$points[, 2],
       col = colori_zone[zone], pch = 19, cex = 1.2, asp = 1,
       xlab = sprintf("PCoA 1 (%.1f%%)", percentuali[1]),
       ylab = sprintf("PCoA 2 (%.1f%%)", percentuali[2]),
       ylim = range(ord$points[, 2]) + c(-margine, margine),
       main = "Composizione delle comunità lungo il transetto")
  text(ord$points[, 1], ord$points[, 2], labels = ids, pos = 3, cex = .7)
  legend("bottomright", legend = names(colori_zone), col = colori_zone,
         pch = 19, bty = "n", title = "Zona")
  invisible(ord)
}
