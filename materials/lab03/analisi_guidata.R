# LAB03 - Confrontare le evidenze del caso
# Apri Microbiologia_Molecolare.Rproj nella cartella principale del corso.
# Esegui una riga per volta con Ctrl+Invio, quando la lezione la richiede.
# Per disegnare gli alberi è usato il pacchetto ape, incluso nell'ambiente aula.

# Mantieni le cartelle di output della guida. Importa ogni report dopo aver eseguito il relativo comando.
# @lab03 registro
# 1. Controllare la cartella e leggere il registro ----
getwd()
campioni <- read.csv("materials/lab03/registro_campioni.csv")
head(campioni)
dim(campioni)

# @lab03 quast
# 2. Leggere le metriche dei genomi del fascicolo ----
library(ggplot2)
qc <- read.csv("results/lab03/quast/case_quast_summary.csv")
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
if (!interactive() && dev.cur() == 1) pdf(NULL)
print(grafico_quast)
dir.create("results/lab03/plots", recursive = TRUE, showWarnings = FALSE)
ggsave("results/lab03/plots/quast_n50.png", plot = grafico_quast,
       width = 8, height = 5, dpi = 150)
# @lab03 differenza
qc
qc$total_length_bp[qc$sample_id == "P01"] - qc$total_length_bp[qc$sample_id == "E03"]

# @lab03 tassonomia
# 3. Prima il report tassonomico, poi la tipizzazione MLST ----
tassonomia <- read.delim("results/lab03/taxonomy/case_taxonomy.tsv")
table(tassonomia$species)
# @lab03 mlst
# Esegui MLST nel terminale prima di proseguire.
mlst <- read.csv("results/lab03/mlst/case_mlst_summary.csv")
mlst

# @lab03 referto
# 3B. Importare il riepilogo didattico prodotto nel terminale ----
# Terminale: VF-Annotator -i materials/lab03 -o results/lab03/virulence
if (!file.exists("results/lab03/virulence/vf_results.csv")) {
  stop("Esegui prima VF-Annotator nel terminale come indicato nella sezione 3B.")
}
vf <- read.csv("results/lab03/virulence/vf_results.csv")
head(vf)
dim(vf)
colnames(vf)
vf[, c("gene", "description", "frequency_pct")]

# @lab03 matrice_vf
# Trasporre la matrice ----
stopifnot(identical(dim(vf), c(10L, 14L)),
          identical(names(vf)[1:4], c("gene", "description", "frequency_n", "frequency_pct")),
          setequal(names(vf)[5:14], campioni$sample_id))
vf_matrix <- as.matrix(vf[, 5:14])
rownames(vf_matrix) <- vf$gene
vf_matrix
vf_matrix <- t(vf_matrix)
stopifnot(all(vf_matrix %in% 0:1),
          all(colSums(vf_matrix) == vf$frequency_n),
          all(100 * colMeans(vf_matrix) == vf$frequency_pct))
vf_matrix

# @lab03 heatmap
# Mappa di calore ----
library(pheatmap)

mappa_vf <- pheatmap(
  vf_matrix,
  color = c("grey95", "steelblue"),
  breaks = c(-0.5, 0.5, 1.5),
  cluster_rows = FALSE,
  cluster_cols = FALSE,
  legend_breaks = c(0, 1),
  legend_labels = c("Non rilevato", "Rilevato"),
  border_color = "white",
  angle_col = "45",
  fontsize = 11,
  main = "Geni associati alla virulenza"
)
ggsave("results/lab03/plots/vf_heatmap.png", plot = mappa_vf$gtable,
       width = 8, height = 6, dpi = 150, bg = "white")

# @lab03 frequenze
# Frequenze per gene ----

grafico_vf <- ggplot(vf, aes(x = reorder(gene, frequency_pct),
                             y = frequency_pct)) +
  geom_col(fill = "steelblue", width = 0.72) +
  geom_text(aes(label = paste0(frequency_pct, "%")), hjust = -0.15) +
  scale_y_continuous(breaks = seq(0, 100, 20), limits = c(0, 112),
                     expand = c(0, 0)) +
  coord_flip() +
  labs(x = "Gene", y = "Frequenza (%)",
       title = "Frequenza dei geni associati alla virulenza") +
  theme_minimal(base_size = 13) +
  theme(panel.grid.major.y = element_blank(),
        panel.grid.minor = element_blank())
print(grafico_vf)
ggsave("results/lab03/plots/vf_frequency.png", plot = grafico_vf,
       width = 8, height = 5, dpi = 150)

# @lab03 distanze
# 4. La prima colonna del CSV diventa il nome delle righe ----
distanze_snp <- read.csv("results/lab03/snp/case_snp_distances.csv", row.names = 1, check.names = FALSE)
dim(distanze_snp)
rownames(distanze_snp)
colnames(distanze_snp)
# @lab03 celle
distanze_snp["P01", "F01"]
distanze_snp["F01", "P01"]
distanze_snp["P01", "P01"]

# @lab03 riga
# 5. Osservare la riga di P01 e riprodurre la figura a due pannelli ----
distanze_snp["P01", ]
# @lab03 matrice_snp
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
disegna_matrice <- function() {
  par_precedente <- par(no.readonly = TRUE)
  par(mfrow = c(1, 2), mar = c(8, 7, 3, 1))
  plot_matrice(distanze_snp, "Tutti gli isolati", max(distanze_snp))
  plot_matrice(matrice_dettaglio, "Dettaglio: pazienti, F01, E01", max(matrice_dettaglio))
  par(par_precedente)
}
svg("results/lab03/plots/distanze_snp.svg", width = 11, height = 5.5)
disegna_matrice()
dev.off()
png("results/lab03/plots/distanze_snp.png",
    width = 11, height = 5.5, units = "in", res = 150)
disegna_matrice()
dev.off()

# @lab03 confronto
# 6. Una riga per ciascun campione del ristorante ----
ids_confronto <- c("F01", "E01", "E02", "E03", "F02")
confronto <- data.frame(
  campione = ids_confronto,
  SNP_P01 = as.numeric(distanze_snp["P01", ids_confronto]),
  SNP_P02 = as.numeric(distanze_snp["P02", ids_confronto])
)
confronto

# @lab03 p01
# 7. Confronta prima P01, poi prova a sostituire SNP_P01 con SNP_P02 ----
disegna_p01 <- function() {
  barplot(
    confronto$SNP_P01,
    names.arg = confronto$campione,
    ylab = "Differenze core-SNP",
    col = "#087e8b",
    main = "Distanze da P01"
  )
}
if (interactive()) disegna_p01()
png("results/lab03/plots/distanze_p01.png",
    width = 7, height = 5, units = "in", res = 150)
disegna_p01()
dev.off()

# @lab03 pazienti
# 8. Distanze dai due pazienti ----
valori <- rbind(P01 = confronto$SNP_P01, P02 = confronto$SNP_P02)
disegna_pazienti <- function() {
  posizioni <- barplot(
    valori, beside = TRUE, horiz = TRUE,
    names.arg = confronto$campione, las = 1,
    col = c("#0072b2", "#d55e00"),
    xlab = "Differenze core-SNP", xlim = c(0, 270),
    legend.text = TRUE, args.legend = list(x = "bottomright", bty = "n")
  )
  text(valori, posizioni, labels = valori, pos = 4, cex = 0.85)
}
if (interactive()) disegna_pazienti()
png("results/lab03/plots/distanze_pazienti.png",
    width = 9, height = 5, units = "in", res = 150)
disegna_pazienti()
dev.off()

# @lab03 riepilogo
# 9. Controllare i numeri nella matrice e salvare il riepilogo ----
gruppo <- c("P01", "P02", "F01", "E01")
distanze_snp[gruppo, gruppo]
write.csv(confronto, "results/lab03/distanze_pazienti.csv", row.names = FALSE)

# @lab03 alberi
# 10. Disegnare le topologie dai file Newick forniti da phylo-finder ----
albero_originale <- ape::read.tree("results/lab03/tree/case_tree_original.nwk")
albero_filtrato <- ape::read.tree("results/lab03/tree/case_tree_filtered.nwk")
disegna_alberi <- function() {
  par_precedente <- par(no.readonly = TRUE)
  par(mfrow = c(1, 2), mar = c(2, 1, 3, 1))
  plot(albero_originale, use.edge.length = FALSE, show.node.label = TRUE,
       cex = 0.62, main = "Prima del filtro")
  plot(albero_filtrato, use.edge.length = FALSE, show.node.label = FALSE,
       cex = 0.62, main = "Dopo il filtro")
  par(par_precedente)
}
svg("results/lab03/plots/alberi_confronto.svg", width = 11, height = 5.5)
disegna_alberi()
dev.off()
png("results/lab03/plots/alberi_confronto.png",
    width = 11, height = 5.5, units = "in", res = 150)
disegna_alberi()
dev.off()

# Conclusione da scrivere in un file di testo: una proposta, due numeri dal
# dataset, una spiegazione alternativa e il dato indipendente che manca.
