# LAB03 - Confrontare le evidenze del caso
# Apri Microbiologia_Molecolare.Rproj nella cartella principale del corso.
# Esegui una riga per volta con Ctrl+Invio, quando la lezione la richiede.
# Per disegnare gli alberi è usato il pacchetto ape, incluso nell'ambiente aula.

# Mantieni le cartelle di output della guida. Importa ogni report dopo aver eseguito il relativo comando.
# @lab03 registro
# 1. fastp · Leggere il registro e confrontare reads e basi mantenute ----
getwd()
campioni <- read.csv("materials/lab03/registro_campioni.csv")
head(campioni)
dim(campioni)

# @lab03 mantenute
library(ggplot2)
source("materials/lab03/grafici.R", local = TRUE)
dir.create("results/lab03/plots", recursive = TRUE, showWarnings = FALSE)
trim <- read.csv("results/lab03/trim/riepilogo.csv")
trim[, c("sample_id", "reads_retained_pct", "bp_retained_pct")]
grafico_trim <- ggplot(trim, aes(y = sample_id)) +
  geom_segment(aes(x = bp_retained_pct, xend = reads_retained_pct,
                   yend = sample_id), color = "grey65") +
  geom_point(aes(x = reads_retained_pct, color = "Reads"), size = 3) +
  geom_point(aes(x = bp_retained_pct, color = "Basi"), size = 3) +
  scale_color_manual(values = c(Reads = "#185599", Basi = "#B64B09")) +
  labs(x = "Percentuale mantenuta (%)", y = "Isolato", color = NULL) +
  theme_minimal(base_size = 14)
mostra_grafico(grafico_trim, "ritenzione.png")

# @lab03 quast
# 2. QUAST · Confrontare gli N50 degli assemblaggi ----
qc <- read.csv("results/lab03/quast/case_quast_summary.csv")
quadro <- merge(qc, campioni, by = "sample_id")
quadro[, c("sample_id", "origine", "contigs", "N50_bp")]
table(quadro$contigs)

grafico_quast <- ggplot(quadro, aes(x = N50_bp / 1000000,
                                   y = reorder(sample_id, N50_bp),
                                   color = origine)) +
  geom_point(size = 4) +
  scale_color_manual(values = c(alimento = "#B64B09", ambiente = "#007D73",
                                confronto = "#66548E", paziente = "#185599")) +
  labs(x = "N50 (Mb)", y = "Isolato", color = "Provenienza") +
  theme_minimal(base_size = 14)
mostra_grafico(grafico_quast, "quast_n50.png")

# @lab03 contig
grafico_contig <- ggplot(quadro, aes(x = contigs,
                                    y = reorder(sample_id, N50_bp),
                                    fill = origine)) +
  geom_col(width = 0.7) +
  scale_x_continuous(breaks = 0:max(quadro$contigs)) +
  scale_fill_manual(values = c(alimento = "#B64B09", ambiente = "#007D73",
                               confronto = "#66548E", paziente = "#185599")) +
  labs(x = "Numero di contig", y = "Isolato", fill = "Provenienza") +
  theme_minimal(base_size = 14)
mostra_grafico(grafico_contig, "quast_contig.png")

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

# @lab03 profili
profili <- merge(tassonomia, mlst, by = "sample_id")
profili$tipo <- paste0("ST", profili$sequence_type)
profili$tipo[profili$sequence_type == "-"] <- "Non assegnato"
grafico_profili <- ggplot(profili, aes(x = tipo, y = sample_id, color = species)) +
  geom_point(size = 4) +
  labs(x = "Tipo di sequenza", y = "Isolato", color = "Specie") +
  theme_minimal(base_size = 14)
mostra_grafico(grafico_profili, "profili.png")

# @lab03 referto
# 3B. Importare il riepilogo didattico prodotto nel terminale ----
# Terminale: VF-Annotator -i materials/lab03 -o results/lab03/virulence
vf <- read.csv("results/lab03/virulence/vf_results.csv")
head(vf)
dim(vf)
colnames(vf)
vf[, c("gene", "description", "frequency_pct")]

# @lab03 matrice_vf
# Trasporre la matrice ----
vf_matrix <- as.matrix(vf[, 5:14])
rownames(vf_matrix) <- vf$gene
vf_matrix
vf_matrix <- t(vf_matrix)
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

# @lab03 anello
isolato <- "P01"
profilo <- data.frame(gene = vf$gene, esito = vf[[isolato]])
profilo

anello <- ggplot(profilo, aes(x = gene, y = 1, fill = factor(esito))) +
  geom_col(width = 0.96, colour = "white") +
  coord_polar() +
  ylim(-1.6, 1) +
  scale_fill_manual(values = c("0" = "#dae3eb", "1" = "#126b69"),
                    labels = c("0" = "Non segnalato", "1" = "Segnalato")) +
  labs(title = paste("Profilo delle annotazioni di", isolato), fill = NULL) +
  theme_void(base_size = 14) +
  theme(axis.text.x = element_text(colour = "#17344a"),
        plot.title = element_text(hjust = 0.5))
mostra_grafico(anello, "profilo_circolare.png")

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
mostra_grafico(grafico_vf, "vf_frequency.png")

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
campioni_dettaglio <- c("P01", "P02", "F01", "E01")
matrice_dettaglio <- distanze_snp[campioni_dettaglio, campioni_dettaglio]
mostra_matrice(distanze_snp, matrice_dettaglio)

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
# 7. Distanze da P01 ----
barre("distanze_p01.png", 7, {
  barplot(
    confronto$SNP_P01,
    names.arg = confronto$campione,
    ylab = "Differenze core-SNP",
    col = "#087e8b",
    main = "Distanze da P01"
  )
})

# @lab03 pazienti
# 8. Distanze dai due pazienti ----
valori <- rbind(P01 = confronto$SNP_P01, P02 = confronto$SNP_P02)
barre("distanze_pazienti.png", 9, {
  posizioni <- barplot(
    valori, beside = TRUE, horiz = TRUE,
    names.arg = confronto$campione, las = 1,
    col = c("#0072b2", "#d55e00"),
    xlab = "Differenze core-SNP", xlim = c(0, 270),
    legend.text = TRUE, args.legend = list(x = "bottomright", bty = "n")
  )
  text(valori, posizioni, labels = valori, pos = 4, cex = 0.85)
})

# @lab03 riepilogo
# 9. Controllare i numeri nella matrice e salvare il riepilogo ----
gruppo <- c("P01", "P02", "F01", "E01")
distanze_snp[gruppo, gruppo]
write.csv(confronto, "results/lab03/distanze_pazienti.csv", row.names = FALSE)

# @lab03 alberi
# 10. Disegnare le topologie dai file Newick forniti da phylo-finder ----
albero_originale <- ape::read.tree("results/lab03/tree/case_tree_original.nwk")
albero_filtrato <- ape::read.tree("results/lab03/tree/case_tree_filtered.nwk")
mostra_alberi(albero_originale, albero_filtrato)
