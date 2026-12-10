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
# Questa tabella riguarda i dieci isolati, NON il piccolo esempio di workflow.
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

# 7. Salvare il riepilogo letto, senza sovrascrivere i dati originali.
dir.create("results/lab03", recursive = TRUE, showWarnings = FALSE)
riepilogo <- data.frame(campione = confronto, distanza_da_P01 = valori)
write.csv(riepilogo, "results/lab03/distanze_da_P01.csv", row.names = FALSE)

# Conclusione da scrivere in un file di testo: una proposta, due numeri dal
# dataset, una spiegazione alternativa e il dato indipendente che manca.
