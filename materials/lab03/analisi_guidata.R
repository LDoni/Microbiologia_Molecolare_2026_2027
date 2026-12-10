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

# 7. Rappresentare in una rete le distanze da entrambi gli isolati ospedalieri.
pazienti <- c("P01", "P02")
altri <- setdiff(rownames(dist), pazienti)
coordinate <- data.frame(
  id = rownames(dist),
  x = ifelse(rownames(dist) %in% pazienti, 0, 3),
  y = NA_real_
)
coordinate$y[coordinate$id == "P01"] <- 0.65
coordinate$y[coordinate$id == "P02"] <- -0.65
coordinate$y[match(altri, coordinate$id)] <- seq(2.1, -2.1, length.out = length(altri))

categoria <- c(P01 = "Paziente", P02 = "Paziente",
               F01 = "Alimento", F02 = "Alimento",
               E01 = "Ambiente", E02 = "Ambiente", E03 = "Ambiente",
               C01 = "Confronto", C02 = "Confronto", C03 = "Confronto")
colori <- c(Paziente = "#d1495b", Alimento = "#edae49",
            Ambiente = "#00798c", Confronto = "#6c757d")
plot(NA, xlim = c(-1.25, 4.25), ylim = c(-2.8, 2.8), axes = FALSE,
     xlab = "", ylab = "", main = "Distanze genomiche dagli isolati ospedalieri")
for (p in pazienti) {
  for (id in altri) {
    distanza <- dist[p, id]
    colore <- adjustcolor("#596579", alpha.f = max(0.08, 0.85 / (1 + distanza / 20)))
    larghezza <- 0.3 + 4 / (1 + sqrt(distanza))
    segments(coordinate$x[coordinate$id == p], coordinate$y[coordinate$id == p],
             coordinate$x[coordinate$id == id], coordinate$y[coordinate$id == id],
             col = colore, lwd = larghezza)
    if (distanza <= 20) {
      text(1.5, mean(c(coordinate$y[coordinate$id == p], coordinate$y[coordinate$id == id])),
           labels = distanza, pos = if (p == "P01") 3 else 1, cex = 0.8)
    }
  }
}
segments(coordinate$x[coordinate$id == "P01"], coordinate$y[coordinate$id == "P01"],
         coordinate$x[coordinate$id == "P02"], coordinate$y[coordinate$id == "P02"],
         col = "#596579", lwd = 0.3 + 4 / (1 + sqrt(dist["P01", "P02"])))
text(-0.2, 0, labels = dist["P01", "P02"], pos = 2, cex = 0.8)
points(coordinate$x, coordinate$y, pch = 21, cex = 1.6,
       bg = colori[categoria[coordinate$id]], col = "white", lwd = 1.5)
text(-0.18, coordinate$y[coordinate$id %in% pazienti],
     labels = coordinate$id[coordinate$id %in% pazienti], pos = 2, cex = 0.9)
text(3.18, coordinate$y[coordinate$id %in% altri],
     labels = coordinate$id[coordinate$id %in% altri], pos = 4, cex = 0.9)
legend("bottom", inset = 0.02, horiz = TRUE, bty = "n", xpd = NA,
       legend = names(colori), pch = 21, pt.bg = colori, col = "white")

# 8. Salvare il riepilogo letto, senza sovrascrivere i dati originali.
dir.create("results/lab03", recursive = TRUE, showWarnings = FALSE)
riepilogo <- data.frame(campione = confronto, distanza_da_P01 = valori)
write.csv(riepilogo, "results/lab03/distanze_da_P01.csv", row.names = FALSE)

# Conclusione da scrivere in un file di testo: una proposta, due numeri dal
# dataset, una spiegazione alternativa e il dato indipendente che manca.
