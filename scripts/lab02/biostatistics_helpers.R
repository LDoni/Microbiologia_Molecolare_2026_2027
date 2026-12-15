# Helper functions for the SEA4BLUE biostatistics lesson.
# Eseguire dalla radice del progetto.
source("scripts/lab02/funzioni_sea4blue.R")

zone_colors <- c(ANW = "#4280fc", ANC = "#ffb452", ANE = "#f7170a")

prepare_biostatistics_ps <- function(ps) {
  list(ps_counts = conteggi_ambientali(ps), ps_clean = filtra_sea4blue(ps))
}

# Solo per l'approfondimento: mantenere separata la trasformazione log-CSS.
prepare_log_css <- function(ps_clean) {

  data.metagenomeSeq <- phyloseq_to_metagenomeSeq(ps_clean)
  p <- cumNormStat(data.metagenomeSeq)
  data.cumnorm <- cumNorm(data.metagenomeSeq, p = p)
  data.CSS <- MRcounts(data.cumnorm, norm = TRUE, log = TRUE)

  ps_css <- ps_clean
  otu_table(ps_css) <- otu_table(data.CSS, taxa_are_rows = TRUE)
  sample_names(ps_css) <- sample_data(ps_css)$SampleName

  ps_css
}

# Ricchezza attesa nel campionamento senza reinserimento, senza estrazioni casuali.
calculate_rarefaction_curves <- function(psdata, depths) {
  counts <- as(otu_table(psdata), "matrix")
  if (taxa_are_rows(psdata)) counts <- t(counts)
  totals <- rowSums(counts)
  sizes <- sort(unique(c(depths[depths <= max(totals)], totals)))
  do.call(rbind, lapply(sizes, function(n) {
    keep <- totals >= n
    # Somma delle probabilità di osservare ciascuna ASV in n estrazioni
    # senza reinserimento. lchoose evita coefficienti binomiali enormi.
    expected <- apply(counts[keep, , drop = FALSE], 1, function(x) {
      N <- sum(x)
      sum(-expm1(lchoose(N - x[x > 0], n) - lchoose(N, n)))
    })
    data.frame(Sample = rownames(counts)[keep], Depth = n, Expected = as.numeric(expected))
  }))
}

prepare_composition_data <- function(ps_clean, top_n = 20) {
  physeq_perc <- transform_sample_counts(ps_clean, function(x) 100 * x / sum(x))

  glom <- tax_glom(physeq_perc, taxrank = "Genus", NArm = FALSE)
  data_glom <- psmelt(glom)
  data_glom$Zone <- factor(as.character(data_glom$Zone), levels = c("ANW", "ANC", "ANE"))

  topGenera <- data_glom |>
    dplyr::filter(!is.na(Genus)) |>
    dplyr::group_by(Genus) |>
    dplyr::summarise(total = sum(Abundance), .groups = "drop") |>
    dplyr::slice_max(total, n = top_n) |>
    dplyr::pull(Genus)

  genera <- sort(unique(stats::na.omit(data_glom$Genus)))
  color <- setNames(grDevices::hcl.colors(length(genera), "Dynamic"), genera)
  color[topGenera] <- grDevices::hcl.colors(length(topGenera), "Dark 3")
  stopifnot(all(abs(tapply(data_glom$Abundance, data_glom$Sample, sum) - 100) < 1e-7))

  list(
    physeq_perc = physeq_perc,
    glom = glom,
    data_glom = data_glom,
    topGenera = topGenera,
    color = color
  )
}

prepare_rda_data <- function(ps_rel, alpha) {
  ps_rda <- transform_sample_counts(ps_rel, sqrt)
  stopifnot(setequal(sample_names(ps_rda), alpha$Sample))
  sample_data(ps_rda)$Richness <- alpha$Observed[
    match(sample_names(ps_rda), alpha$Sample)
  ]

  RDA <- ordinate(ps_rda, "RDA", formula = ~ Richness + Longitude)

  arrowmat <- vegan::scores(RDA, display = "bp")
  arrowdf <- data.frame(labels = rownames(arrowmat), arrowmat)

  list(
    ps_rda = ps_rda,
    RDA = RDA,
    arrowdf = arrowdf
  )
}
