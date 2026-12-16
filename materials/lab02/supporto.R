# Questa funzione mostra il grafico e ne salva una copia PNG.
# Le analisi e le istruzioni ggplot rimangono visibili nello script.
mostra_grafico <- function(grafico, nome, larghezza = 9, altezza = 6) {
  print(grafico)
  ggsave(file.path(cartella_risultati, nome), plot = grafico,
         width = larghezza, height = altezza, units = "in", dpi = 150)
  invisible(grafico)
}

# Con Rscript, raccogliamo anche i grafici in un PDF, senza bisogno della GUI.
if (!interactive()) {
  pdf(file.path(cartella_risultati, "grafici_lab02.pdf"), width = 11, height = 7)
}

matrice_campioni <- function(oggetto) {
  m <- as(otu_table(oggetto), "matrix")
  if (taxa_are_rows(oggetto)) m <- t(m)
  m
}

curve_attese <- function(counts_alpha) {
  do.call(rbind, lapply(rownames(counts_alpha), function(id) {
    x <- counts_alpha[id, ]
    x <- x[x > 0]
    # Manteniamo le profondita' mostrate nel grafico originale SEA4BLUE,
    # aggiungendo la profondita' finale effettiva del campione.
    profondita <- sort(unique(c(1L, 10L, 100L, 1000L,
                                seq(10000L, 1000000L, by = 10000L), sum(x))))
    profondita <- profondita[profondita <= sum(x)]
    attese <- vapply(profondita, function(n) {
      sum(-expm1(lchoose(sum(x) - x, n) - lchoose(sum(x), n)))
    }, numeric(1))
    data.frame(Sample = id, Depth = profondita, Observed = attese)
  }))
}

chiudi_grafici <- function() {
  if (!interactive()) dev.off()
}
