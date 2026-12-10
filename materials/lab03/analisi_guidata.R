# LAB03 - Confrontare le evidenze del caso
# Apri Microbiologia_Molecolare.Rproj nella cartella principale del corso.
# Esegui una riga per volta con Ctrl+Invio, quando la lezione la richiede.
# Non servono pacchetti aggiuntivi.

# 1. Controllare la cartella e leggere il registro.
getwd()
campioni <- read.csv("materials/lab03/registro_campioni.csv")
head(campioni)
dim(campioni)

# 2. Leggere le metriche dei genomi del fascicolo.
qc <- read.csv("results/lab03/quast/case_quast_summary.csv")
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

# 6. Un grafico delle distanze dal solo campione P01.
# P01 non è automaticamente l'antenato né il primo paziente infettato.
confronto <- c("P02", "F01", "E01", "E02", "F02", "E03")
valori <- as.numeric(dist["P01", confronto])
barplot(valori, names.arg = confronto, col = "#087e8b",
        ylab = "Differenze nel core confrontato (SNP)",
        main = "Distanze da P01", ylim = c(0, 260))

# 7. Confrontare le distanze dei due isolati ospedalieri dai campioni del ristorante.
# La matrice contiene anche gli isolati di confronto; qui mostriamo i cinque
# campioni raccolti al ristorante per leggere meglio le distanze più piccole.
campioni_ristorante <- c("F01", "E01", "E02", "E03", "F02")
y <- seq_along(campioni_ristorante)
dist_p01 <- as.numeric(dist["P01", campioni_ristorante])
dist_p02 <- as.numeric(dist["P02", campioni_ristorante])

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

# 8. Salvare il riepilogo letto, senza sovrascrivere i dati originali.
dir.create("results/lab03", recursive = TRUE, showWarnings = FALSE)
riepilogo <- data.frame(campione = confronto, distanza_da_P01 = valori)
write.csv(riepilogo, "results/lab03/distanze_da_P01.csv", row.names = FALSE)

# Conclusione da scrivere in un file di testo: una proposta, due numeri dal
# dataset, una spiegazione alternativa e il dato indipendente che manca.
