# LAB03 - Confrontare le evidenze del caso
# Apri Microbiologia_Molecolare.Rproj nella cartella principale del corso.
# Esegui una riga per volta con Ctrl+Invio, quando la lezione la richiede.
# ape legge i file Newick. Tutte le figure usano ggplot2.

# Mantieni le cartelle di output della guida. Importa ogni report dopo aver eseguito il relativo comando.
# @lab03 registro
# 1. fastp · Leggere il registro e confrontare reads e basi mantenute ----
getwd()
campioni <- read.csv("materials/lab03/registro_campioni.csv")
head(campioni)
dim(campioni)

# @lab03 mantenute
library(ggplot2)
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
print(grafico_trim)
ggsave("results/lab03/plots/ritenzione.png", plot = grafico_trim,
       width = 8, height = 5, dpi = 150)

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
print(grafico_quast)
ggsave("results/lab03/plots/quast_n50.png", plot = grafico_quast,
       width = 8, height = 5, dpi = 150)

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
print(grafico_contig)
ggsave("results/lab03/plots/quast_contig.png", plot = grafico_contig,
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
table(mlst$sequence_type)

# @lab03 profili
profili <- merge(tassonomia, mlst, by = "sample_id")
profili$tipo <- paste0("ST", profili$sequence_type)
profili$tipo[profili$sequence_type == "-"] <- "Non assegnato"
grafico_profili <- ggplot(profili, aes(x = tipo, y = sample_id, color = species)) +
  geom_point(size = 4) +
  labs(x = "Tipo di sequenza", y = "Isolato", color = "Specie") +
  theme_minimal(base_size = 14)
print(grafico_profili)
ggsave("results/lab03/plots/profili.png", plot = grafico_profili,
       width = 8, height = 5, dpi = 150)

# @lab03 referto
# 3B. Importare il riepilogo didattico prodotto nel terminale ----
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
vf_lungo <- as.data.frame(as.table(vf_matrix))
names(vf_lungo) <- c("Isolato", "Gene", "Esito")
mappa_vf <- ggplot(vf_lungo, aes(x = Gene, y = Isolato)) +
  geom_tile(aes(fill = factor(Esito)), colour = "white") +
  scale_fill_manual(values = c("grey95", "steelblue"),
                    labels = c("Non segnalato", "Segnalato")) +
  scale_y_discrete(limits = rev(rownames(vf_matrix))) +
  labs(fill = NULL) +
  theme_minimal(base_size = 13)
print(mappa_vf)
ggsave("results/lab03/plots/vf_heatmap.png", plot = mappa_vf,
       width = 8, height = 6, dpi = 150)

# @lab03 riepilogo_genomi
tipizzazione <- profili[, c("sample_id", "genus", "species", "sequence_type", "recA_allele", "tipo")]
genomi <- merge(quadro, tipizzazione, by = "sample_id")
genomi <- merge(genomi, trim, by = "sample_id")
annotazioni <- data.frame(sample_id = rownames(vf_matrix), vf_matrix)
genomi <- merge(genomi, annotazioni, by = "sample_id")
genomi[, c("sample_id", "total_length_bp", "GC_percent", "contigs", "N50_bp", "tipo")]

write.csv(genomi, "results/lab03/profili_genomici.csv", row.names = FALSE)

# @lab03 profilo_circolare
isolato <- "P01"
geni <- sort(vf$gene)
scheda <- genomi[genomi$sample_id == isolato, ]
profilo <- data.frame(gene = vf$gene, esito = vf[[isolato]], n = vf$frequency_n)

circolare <- ggplot(profilo, aes(x = gene)) +
  geom_col(aes(y = n + 4), fill = "#C66A21", colour = "white") +
  geom_col(aes(y = 4, fill = factor(esito)), colour = "white") +
  geom_text(aes(y = 2, label = esito), colour = "white") +
  geom_text(aes(y = n + 5, label = n), colour = "#753813") +
  scale_fill_manual(values = c("0" = "#657786", "1" = "#00776D"),
                    labels = c("Non segnalato", "Segnalato")) +
  scale_y_continuous(limits = c(-6, 16)) +
  coord_polar() +
  labs(title = paste(isolato, scheda$species, scheda$tipo),
       subtitle = paste(scheda$total_length_bp, "bp  |  GC", scheda$GC_percent,
                        "%  |  Contig", scheda$contigs, " |  N50", scheda$N50_bp, "bp"),
       fill = isolato, caption = "Arancione: numero di isolati con segnalazione su 10") +
  theme_void(base_size = 14) +
  theme(axis.text.x = element_text(face = "italic"), legend.position = "bottom")
print(circolare)
ggsave("results/lab03/plots/profilo_circolare.png", plot = circolare,
       width = 8, height = 8, dpi = 200, bg = "white")
ggsave("results/lab03/plots/profilo_circolare.svg", plot = circolare,
       width = 8, height = 8, device = grDevices::svg, bg = "white")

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
library(ggplot2)
matrice_snp <- as.matrix(distanze_snp)
tutti <- as.data.frame(as.table(matrice_snp))
names(tutti) <- c("Riga", "Colonna", "SNP")
tutti$Gruppo <- "1. Tutti gli isolati"
tutti$Colore <- tutti$SNP / max(tutti$SNP)

# @lab03 dettaglio_snp
campioni_dettaglio <- c("P01", "P02", "F01", "E01")
dettaglio <- tutti[tutti$Riga %in% campioni_dettaglio & tutti$Colonna %in% campioni_dettaglio, ]
dettaglio$Gruppo <- "2. Pazienti, F01 ed E01"
dettaglio$Colore <- dettaglio$SNP / max(dettaglio$SNP)

# @lab03 salva_snp
celle <- rbind(tutti, dettaglio)
celle$Riga <- factor(celle$Riga, levels = rev(rownames(matrice_snp)))
figura_snp <- ggplot(celle, aes(x = Colonna, y = Riga)) +
  geom_tile(aes(fill = Colore), colour = "white") +
  geom_text(aes(label = SNP), size = 3) +
  facet_wrap(~ Gruppo, scales = "free") +
  scale_fill_gradient(low = "#fff7bc", high = "#e36a36", guide = "none") +
  labs(x = NULL, y = NULL, caption = "Differenze core-SNP. Intensità relativa al massimo di ciascun pannello.") +
  theme_minimal(base_size = 12)
print(figura_snp)
ggsave("results/lab03/plots/distanze_snp.png", plot = figura_snp,
       width = 11, height = 5.5, dpi = 150)
ggsave("results/lab03/plots/distanze_snp.svg", plot = figura_snp,
       width = 11, height = 5.5, device = grDevices::svg)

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
grafico_p01 <- ggplot(confronto, aes(x = campione, y = SNP_P01)) +
  geom_col(fill = "#087e8b") +
  geom_text(aes(label = SNP_P01), vjust = -0.3) +
  labs(x = "Campione", y = "Differenze core-SNP rispetto a P01") +
  theme_minimal(base_size = 14)
print(grafico_p01)

# @lab03 salva_p01
ggsave("results/lab03/plots/distanze_p01.png", plot = grafico_p01,
       width = 7, height = 5, dpi = 150)

# @lab03 pazienti
pazienti <- stack(confronto[c("SNP_P01", "SNP_P02")])
names(pazienti) <- c("SNP", "Paziente")
pazienti$Campione <- rep(confronto$campione, 2)
grafico_pazienti <- ggplot(pazienti, aes(x = SNP, y = Campione, fill = Paziente)) +
  geom_col(position = "dodge", orientation = "y") +
  geom_text(aes(label = SNP), position = position_dodge(0.9, orientation = "y"), hjust = -0.2) +
  scale_x_continuous(expand = expansion(mult = c(0, 0.15))) +
  scale_fill_manual(values = c("#0072b2", "#d55e00"), labels = c("P01", "P02")) +
  labs(x = "Differenze core-SNP") +
  theme_minimal(base_size = 14)
print(grafico_pazienti)

# @lab03 salva_pazienti
ggsave("results/lab03/plots/distanze_pazienti.png", plot = grafico_pazienti,
       width = 9, height = 5, dpi = 150)

# @lab03 rete
# Rete delle distanze brevi tra isolati
ids <- rownames(distanze_snp)
coordinate <- data.frame(
  sample_id = ids,
  x = cos(seq(0, 2 * pi, length.out = length(ids) + 1)[-1]),
  y = sin(seq(0, 2 * pi, length.out = length(ids) + 1)[-1])
)
colnames(coordinate)[1] <- "sample_id"
archi <- as.data.frame(as.table(as.matrix(distanze_snp)))
names(archi) <- c("da", "a", "SNP")
archi <- archi[match(archi$da, rownames(distanze_snp)) < match(archi$a, rownames(distanze_snp)) & archi$SNP <= 20, ]
archi <- merge(archi, coordinate, by.x = "da", by.y = "sample_id")
archi <- merge(archi, coordinate, by.x = "a", by.y = "sample_id", suffixes = c("_da", "_a"))
nodi <- merge(coordinate, campioni, by = "sample_id")
rete <- ggplot() +
  geom_segment(data = archi, aes(x = x_da, y = y_da, xend = x_a, yend = y_a, linewidth = SNP),
               colour = "grey55", alpha = 0.75) +
  geom_point(data = nodi, aes(x, y, colour = origine), size = 5) +
  geom_text(data = nodi, aes(x, y, label = sample_id), nudge_y = 0.09, size = 3.5) +
  scale_linewidth(range = c(1.3, 0.5), name = "Core-SNP") +
  scale_colour_manual(values = c(alimento = "#B64B09", ambiente = "#007D73",
                                 confronto = "#66548E", paziente = "#185599")) +
  coord_equal() +
  labs(title = "Isolati collegati da distanze core-SNP ≤ 20", colour = "Provenienza") +
  theme_void(base_size = 13)
ggsave("results/lab03/plots/rete_core_snp.png", plot = rete, width = 8, height = 7, dpi = 150)
print(rete)

# @lab03 riepilogo
# 9. Controllare i numeri nella matrice e salvare il riepilogo ----
gruppo <- c("P01", "P02", "F01", "E01")
distanze_snp[gruppo, gruppo]
write.csv(confronto, "results/lab03/distanze_pazienti.csv", row.names = FALSE)

# @lab03 alberi
# 10. Disegnare le topologie dai file Newick forniti da phylo-finder ----
albero_originale <- ape::read.tree("results/lab03/tree/case_tree_original.nwk")
albero_filtrato <- ape::read.tree("results/lab03/tree/case_tree_filtered.nwk")
albero_originale$tip.label
albero_filtrato$tip.label

# @lab03 rami
# Le coordinate servono solo a disporre i rami sulla pagina.
alberi <- list("1. Prima del filtro" = albero_originale,
               "2. Dopo il filtro" = albero_filtrato)
rami <- data.frame()
for (nome in names(alberi)) {
  albero <- alberi[[nome]]
  padre <- albero$edge[, 1]
  figlio <- albero$edge[, 2]
  x <- -ape::node.depth(albero, method = 2)
  y <- ape::node.height(albero)
  etichette <- c(albero$tip.label, albero$node.label)
  ramo <- data.frame(pannello = nome, x = x[padre], y = y[padre],
                     fine_x = x[figlio], fine_y = y[figlio],
                     etichetta = etichette[figlio],
                     foglia = figlio <= length(albero$tip.label))
  rami <- rbind(rami, ramo)
}

# @lab03 disegno_alberi
isolati <- rami[rami$foglia, ]
supporti <- rami[!rami$foglia & !is.na(rami$etichetta) & rami$etichetta != "", ]
supporti$etichetta <- as.numeric(supporti$etichetta)
grafico_alberi <- ggplot(rami) +
  geom_segment(aes(x = x, y = y, xend = x, yend = fine_y)) +
  geom_segment(aes(x = x, y = fine_y, xend = fine_x, yend = fine_y)) +
  geom_text(data = isolati, aes(fine_x, fine_y, label = etichetta),
            hjust = -0.2, colour = "#075d43", fontface = "bold") +
  geom_label(data = supporti, aes(fine_x, fine_y, label = etichetta),
             colour = "#174b92", fill = "white", size = 3.5) +
  facet_wrap(~ pannello) +
  xlim(NA, 0.4) +
  theme_void(base_size = 14)
print(grafico_alberi)
ggsave("results/lab03/plots/alberi_confronto.png", plot = grafico_alberi,
       width = 11, height = 6, dpi = 150, bg = "white")
ggsave("results/lab03/plots/alberi_confronto.svg", plot = grafico_alberi,
       width = 11, height = 6, device = grDevices::svg, bg = "white")
