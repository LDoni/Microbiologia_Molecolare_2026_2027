# Funzioni grafiche richiamate da analisi_guidata.R.
mostra_grafico <- function(grafico, nome) {
  print(grafico)
  ggplot2::ggsave(file.path("results/lab03/plots", nome), plot = grafico,
                  width = 8, height = 5, dpi = 150)
}

plot_matrice <- function(matrice, titolo, massimo, dimensione) {
  testo <- c(rep("black", 60), rep("white", 40))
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
           cex = dimensione, col = testo[indice])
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

mostra_matrice <- function(distanze_snp, matrice_dettaglio) {
  disegna_matrice <- function() {
    par_precedente <- par(no.readonly = TRUE)
    par(mfrow = c(1, 2), mar = c(8, 7, 3, 1))
    plot_matrice(distanze_snp, "Tutti gli isolati", max(distanze_snp), 0.48)
    plot_matrice(matrice_dettaglio, "Dettaglio: pazienti, F01, E01", max(matrice_dettaglio), 0.72)
    par(par_precedente)
  }
  disegna_matrice()
  svg("results/lab03/plots/distanze_snp.svg", width = 11, height = 5.5)
  disegna_matrice()
  dev.off()
  png("results/lab03/plots/distanze_snp.png",
      width = 11, height = 5.5, units = "in", res = 150)
  disegna_matrice()
  dev.off()
}

mostra_alberi <- function(albero_originale, albero_filtrato) {
  disegna_alberi <- function() {
    par_precedente <- par(no.readonly = TRUE)
    par(mfrow = c(1, 2), mar = c(2, 1, 3, 1))
    plot(albero_originale, use.edge.length = FALSE, show.node.label = TRUE,
         cex = 0.62, main = "Prima del filtro")
    plot(albero_filtrato, use.edge.length = FALSE, show.node.label = FALSE,
         cex = 0.62, main = "Dopo il filtro")
    par(par_precedente)
  }
  disegna_alberi()
  svg("results/lab03/plots/alberi_confronto.svg", width = 11, height = 5.5)
  disegna_alberi()
  dev.off()
  png("results/lab03/plots/alberi_confronto.png",
      width = 11, height = 5.5, units = "in", res = 150)
  disegna_alberi()
  dev.off()
}

# Ripeti lo stesso disegno nel pannello Plots e nel PNG.
barre <- function(nome, larghezza, codice) {
  disegno <- substitute(codice)
  eval(disegno, parent.frame())
  png(file.path("results/lab03/plots", nome), width = larghezza,
      height = 5, units = "in", res = 150)
  on.exit(dev.off())
  eval(disegno, parent.frame())
}
