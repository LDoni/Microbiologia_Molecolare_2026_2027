# Eseguire dopo aver importato distanze_snp.
dir.create("results/lab03/plots", recursive = TRUE, showWarnings = FALSE)

plot_matrice <- function(matrice, titolo, massimo) {
  colori <- colorRampPalette(c("#fff7bc", "#fec44f", "#d95f0e", "#8c2d04"))(100)
  nr <- nrow(matrice)
  nc <- ncol(matrice)

  image(seq_len(nc), seq_len(nr), t(matrice[nr:1, , drop = FALSE]),
        col = colori, zlim = c(0, massimo), axes = FALSE,
        xlim = c(0.5, nc + 1.7), ylim = c(0.5, nr + 0.5), asp = 1,
        xlab = "", ylab = "", main = titolo)
  axis(1, at = seq_len(nc), labels = colnames(matrice), las = 2, cex.axis = 0.55)
  axis(2, at = seq_len(nr), labels = rev(rownames(matrice)), las = 1, cex.axis = 0.55)

  for (i in seq_len(nr)) {
    for (j in seq_len(nc)) {
      indice <- 1 + round(matrice[i, j] / massimo * (length(colori) - 1))
      text(j, nr - i + 1, labels = matrice[i, j],
           cex = if (nr > 6) 0.48 else 0.72,
           col = if (indice > 60) "white" else "black")
    }
  }

  for (k in seq_along(colori)) {
    y0 <- 0.5 + (k - 1) * nr / length(colori)
    y1 <- 0.5 + k * nr / length(colori)
    rect(nc + 0.65, y0, nc + 0.9, y1, col = colori[k], border = NA)
  }
  tacche <- sort(unique(c(0, pretty(c(0, massimo), n = 4), massimo)))
  tacche <- tacche[tacche >= 0 & tacche <= massimo]
  text(nc + 1.0, 0.5 + tacche / massimo * nr, labels = tacche,
       adj = c(0, 0.5), cex = 0.55)
}

campioni_dettaglio <- c("P01", "P02", "F01", "E01")
matrice_dettaglio <- distanze_snp[campioni_dettaglio, campioni_dettaglio]
svg("results/lab03/plots/distanze_snp.svg", width = 11, height = 5.5)
par_precedente <- par(no.readonly = TRUE)
par(mfrow = c(1, 2), mar = c(8, 7, 3, 1))
plot_matrice(distanze_snp, "Tutti gli isolati", max(distanze_snp))
plot_matrice(matrice_dettaglio, "Dettaglio: pazienti, F01, E01", max(matrice_dettaglio))
par(par_precedente)
dev.off()
