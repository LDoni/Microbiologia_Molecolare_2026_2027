# LAB03 - Confrontare le evidenze del caso
# Apri Microbiologia_Molecolare.Rproj nella cartella principale del corso.
# Esegui una riga per volta con Ctrl+Invio, quando la lezione la richiede.
# Per disegnare gli alberi è usato il pacchetto ape, incluso nell'ambiente aula.

# 1. Controllare la cartella e leggere il registro.
getwd()
campioni <- read.csv("materials/lab03/registro_campioni.csv")
head(campioni)
dim(campioni)

# 2. Leggere le metriche dei genomi del fascicolo.
library(ggplot2)
qc <- read.csv("results/lab03/quast/case_quast_summary.csv")
campioni <- read.csv("materials/lab03/registro_campioni.csv")
quadro <- merge(qc, campioni, by = "sample_id")
table(quadro$contigs)

grafico_quast <- ggplot(quadro, aes(x = N50_bp / 1000000,
                                   y = reorder(sample_id, N50_bp),
                                   color = origine)) +
  geom_point(size = 4) +
  scale_color_manual(values = c(alimento = "#B64B09", ambiente = "#007D73",
                                confronto = "#66548E", paziente = "#185599")) +
  labs(x = "N50 (Mb)", y = "Isolato", color = "Provenienza") +
  theme_minimal(base_size = 14)
print(grafico_quast)
qc
qc$total_length_bp[qc$sample_id == "P01"] - qc$total_length_bp[qc$sample_id == "E03"]

# 3. Confrontare una tipizzazione a pochi loci con il confronto genomico.
mlst <- read.csv("results/lab03/mlst/case_mlst_summary.csv")
mlst

# 4. La prima colonna del CSV diventa il nome delle righe.
dist <- read.csv("results/lab03/snp/case_snp_distances.csv", row.names = 1, check.names = FALSE)
dim(dist)
rownames(dist)
colnames(dist)
dist["P01", "F01"]
dist["F01", "P01"]
dist["P01", "P01"]

# 5. Confrontare gli isolati più vicini senza cambiare la matrice originale.
gruppo <- c("P01", "P02", "F01", "E01")
dist[gruppo, gruppo]

# DA FARE: leggi la distanza di E02 e F02 da P01 modificando le etichette.
# Scrivi prima la previsione, poi esegui le due righe.

# 6. Disegnare la matrice completa e un dettaglio con due scale cromatiche.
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
matrice_dettaglio <- dist[campioni_dettaglio, campioni_dettaglio]
svg("results/lab03/plots/distanze_snp.svg", width = 11, height = 5.5)
par_precedente <- par(no.readonly = TRUE)
par(mfrow = c(1, 2), mar = c(8, 7, 3, 1))
plot_matrice(dist, "Tutti gli isolati", max(dist))
plot_matrice(matrice_dettaglio, "Dettaglio: pazienti, F01, E01", max(matrice_dettaglio))
par(par_precedente)
dev.off()

# 7. Grafico delle distanze dal solo campione P01.
# P01 non è automaticamente l'antenato né il primo paziente infettato.
dir.create("results/lab03/plots", recursive = TRUE, showWarnings = FALSE)
confronto <- c("P02", "F01", "E01", "E02", "F02", "E03")
valori <- as.numeric(dist["P01", confronto])
svg("results/lab03/plots/distanze_p01.svg", width = 8, height = 5.5)
barplot(valori, names.arg = confronto, col = "#087e8b",
        ylab = "Differenze nel core confrontato (SNP)",
        main = "Distanze da P01", ylim = c(0, 260))
dev.off()

# 8. Confrontare le distanze dei due isolati ospedalieri dai campioni del ristorante.
# La matrice contiene anche gli isolati di confronto; qui mostriamo i cinque
# campioni raccolti al ristorante per leggere meglio le distanze più piccole.
campioni_ristorante <- c("F01", "E01", "E02", "E03", "F02")
y <- seq_along(campioni_ristorante)
dist_p01 <- as.numeric(dist["P01", campioni_ristorante])
dist_p02 <- as.numeric(dist["P02", campioni_ristorante])
dir.create("results/lab03/plots", recursive = TRUE, showWarnings = FALSE)
svg("results/lab03/plots/distanze_pazienti.svg", width = 9, height = 5.2)

plot(NA, xlim = c(0, 250), ylim = c(0.5, length(campioni_ristorante) + 0.5),
     xaxt = "n", yaxt = "n", xlab = "Differenze nel core confrontato (SNP)",
     ylab = "Campione del ristorante",
     main = "Distanze dai due isolati ospedalieri")
axis(1, at = seq(0, 250, by = 50))
axis(2, at = y, labels = campioni_ristorante, las = 1)
for (i in seq_along(campioni_ristorante)) {
  segments(dist_p01[i], y[i], dist_p02[i], y[i], col = "#b8c0c8", lwd = 2)
}
points(dist_p01, y + 0.10, pch = 16, cex = 1.2, col = "#0072b2")
points(dist_p02, y - 0.10, pch = 17, cex = 1.2, col = "#d55e00")
legend("bottomright", legend = c("P01", "P02"), pch = c(16, 17),
       col = c("#0072b2", "#d55e00"), bty = "n", title = "Paziente")
dev.off()

# 9. Salvare il riepilogo letto, senza sovrascrivere i dati originali.
dir.create("results/lab03", recursive = TRUE, showWarnings = FALSE)
riepilogo <- data.frame(campione = confronto, distanza_da_P01 = valori)
write.csv(riepilogo, "results/lab03/distanze_da_P01.csv", row.names = FALSE)

# 10. Disegnare le topologie dai file Newick prodotti da phylo-finder.
albero_originale <- ape::read.tree("results/lab03/tree/case_tree_original.nwk")
albero_filtrato <- ape::read.tree("results/lab03/tree/case_tree_filtered.nwk")
dir.create("results/lab03/plots", recursive = TRUE, showWarnings = FALSE)
svg("results/lab03/plots/alberi_confronto.svg", width = 11, height = 5.5)
par_precedente <- par(no.readonly = TRUE)
par(mfrow = c(1, 2), mar = c(2, 1, 3, 1))
plot(albero_originale, use.edge.length = FALSE, show.node.label = TRUE,
     cex = 0.62, main = "Prima del filtro")
plot(albero_filtrato, use.edge.length = FALSE, show.node.label = FALSE,
     cex = 0.62, main = "Dopo il filtro")
par(par_precedente)
dev.off()

# Conclusione da scrivere in un file di testo: una proposta, due numeri dal
# dataset, una spiegazione alternativa e il dato indipendente che manca.
