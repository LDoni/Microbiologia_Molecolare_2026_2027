# LAB02 - R e il microbioma atlantico (SEA4BLUE) -----------------------------
# Apri Microbiologia_Molecolare.Rproj dalla cartella principale del corso.
# Esegui una sezione per volta. In RStudio usa Ctrl+Invio.
# Salva lo script con Ctrl+S e rispondi alle domande durante la lezione.
# Gli esempi introduttivi di R e Bray-Curtis sono nella pagina web della lezione.
# Analisi ispirate al materiale di EBosi, phd-microbiome-2026/biostatistica.qmd.

# @lab02 avvio
# 1A. Preparazione della cartella dei risultati ----

getwd()

# Tutti i percorsi sono relativi alla cartella principale del corso.
file_rds <- "materials/Sea4Blue/phyloseq.rds"
file_campioni <- "data-curation/lab02/sequencing_depth.csv"
cartella_risultati <- "results/lab02"
dir.create(cartella_risultati, recursive = TRUE, showWarnings = FALSE)

# Carichiamo i pacchetti già installati nell'ambiente del corso.
library(phyloseq)
library(ggplot2)
library(dplyr)
library(maps)
library(ggrepel)
library(ggside)
library(metagenomeSeq)
library(vegan)

zone_colors <- c(ANW = "#4280fc", ANC = "#ffb452", ANE = "#f7170a")

source("materials/lab02/supporto.R", local = TRUE)

# @lab02 csv
# 1B. Importazione e selezione dei dati ----
# Il CSV riporta i conteggi della tabella ASV e i metadati SEA4BLUE.
file.exists(file_campioni)
campioni <- read.csv(file_campioni)
dim(campioni)
head(campioni, 3)
str(campioni)
names(campioni)
campioni[1:3, c("sample_id", "reads", "Zone")]
# @lab02 controlli

controlli <- campioni[campioni$sample_type == "Control", ]
controlli[, c("sample_id", "SampleName", "reads")]
# @lab02 ambientali
ambientali <- campioni[campioni$sample_type == "Environmental", ]
nrow(ambientali)
table(ambientali$Zone)

# @lab02 na
# 1C. Valori mancanti ----
# NA indica un dato mancante, non uno zero. I controlli non hanno zona oceanica.
is.na(campioni$Zone)
sum(is.na(campioni$Zone))

# @lab02 prime
# 1D. Confrontare i conteggi per campione ----
primi_tre <- campioni[1:3, ]
grafico_primi_tre <- ggplot(primi_tre, aes(x = sample_id, y = reads)) +
  geom_col(fill = "steelblue") +
  labs(x = "Campione", y = "Reads nella tabella ASV")
print(grafico_primi_tre)
# @lab02 altre
# Esercizio: ripeti il grafico per le righe 4:6.
altri_tre <- campioni[4:6, ]
grafico_altri_tre <- ggplot(altri_tre, aes(x = sample_id, y = reads)) +
  geom_col(fill = "darkcyan") +
  labs(x = "Campione", y = "Reads nella tabella ASV")
print(grafico_altri_tre)

# @lab02 oggetto
# 2. SEA4BLUE: esplorazione dell'oggetto phyloseq ----
# I dati sono stati elaborati con DADA2; la tassonomia deriva da SILVA.
# L'oggetto riunisce conteggi delle ASV, tassonomia e metadati.
ps <- readRDS(file_rds)
ps
nsamples(ps)
ntaxa(ps)
# @lab02 tabelle
head(sample_data(ps))
head(tax_table(ps))
taxa_are_rows(ps)

# Orientiamo la matrice: righe = campioni, colonne = ASV.
m <- matrice_campioni(ps)
m[1:6, 1:6]
# @lab02 casella
m["sa1", "ASV1"]
tax_table(ps)["ASV1", "Genus"]
sample_data(ps)["sa1", "Zone"]

# @lab02 metadati
# Metadati: gli identificativi sa1, sa2, ... rimangono invariati.
samdf <- as(sample_data(ps), "data.frame")
samdf$Sample <- rownames(samdf)

# @lab02 mappa
# 3. Mappa del transetto ----
# Mostriamo le stazioni in ordine di navigazione; i controlli non hanno coordinate.
stazioni <- samdf[complete.cases(samdf[, c("Longitude", "Latitude", "Zone", "NavigationDay")]), ]
stazioni <- stazioni[order(stazioni$NavigationDay), ]
world <- map_data("world")
p_mappa <- ggplot() +
  geom_polygon(data = world, aes(long, lat, group = group),
               fill = "grey90", colour = "grey60") +
  geom_path(data = stazioni, aes(Longitude, Latitude, group = 1),
            colour = "black", linewidth = 1) +
  geom_point(data = stazioni, aes(Longitude, Latitude, colour = Zone), size = 3) +
  scale_colour_manual(values = zone_colors) +
  coord_quickmap(xlim = c(-85, -5), ylim = c(20, 45)) +
  labs(x = "Longitude", y = "Latitude", colour = "Zone",
       title = "SEA4BLUE transect") +
  theme_minimal()
print(p_mappa)
ggsave(file.path(cartella_risultati, "02_transetto.png"), plot = p_mappa,
       width = 8, height = 5, dpi = 150)
# Domanda: le zone sono nettamente separate o distribuite lungo un gradiente?

# @lab02 profondita
# 4. Profondità di sequenziamento ----
# I conteggi sono quelli rimasti nella tabella ASV dopo DADA2,
# non il numero di reads prodotte originariamente dal sequenziatore.
depth_df <- data.frame(Sample = sample_names(ps), Reads = sample_sums(ps))
depth_df$SampleName <- samdf[depth_df$Sample, "SampleName"]
depth_df$Zone <- as.character(samdf[depth_df$Sample, "Zone"])
depth_df$Zone[is.na(depth_df$Zone)] <- "Controllo"
print(depth_df)
p_depth <- ggplot(depth_df, aes(reorder(SampleName, Reads), Reads, fill = Zone)) +
  geom_col(width = 0.8) + coord_flip() +
  scale_fill_manual(values = c(zone_colors, Controllo = "grey65")) +
  labs(x = NULL, y = "Reads", title = "Library size") + theme_bw()
print(p_depth)
ggsave(file.path(cartella_risultati, "01_profondita.png"), plot = p_depth,
       width = 8, height = 5, dpi = 150)
# Domanda: che cosa ci dicono i due controlli? Il conteggio da solo basta?

# @lab02 filtri
# 5. Filtraggio: prepariamo i campioni ambientali ----
# Escludiamo i controlli e le sequenze attribuite a mitocondri e cloroplasti.
# Conserviamo le assegnazioni mancanti: NA non significa contaminante.
ps_alpha <- subset_samples(ps, !is.na(Zone) & !(SampleName %in% c("Positive", "Negative")))
ps_alpha <- subset_taxa(ps_alpha,
                        (is.na(Family) | Family != "Mitochondria") &
                        (is.na(Order) | Order != "Chloroplast"))
ps_alpha <- prune_taxa(taxa_sums(ps_alpha) > 0, ps_alpha)
nsamples(ps_alpha)
ntaxa(ps_alpha)

# Per le analisi di composizione e beta diversità escludiamo anche le ASV
# con un unico conteggio complessivo nei campioni ambientali (singletons).
# Per richness e rarefazione conserviamo invece anche queste ASV in ps_alpha.
ps_clean <- prune_taxa(taxa_sums(ps_alpha) > 1, ps_alpha)
ntaxa(ps_clean)

# @lab02 curve
# 6. Curve di rarefazione ----
# Calcoliamo la ricchezza attesa estraendo un numero fissato di
# reads senza reinserimento. Non modifica il dataset e non richiede simulazioni.
counts_alpha <- matrice_campioni(ps_alpha)

# Ogni curva termina alla profondità effettiva del campione.
rarefazione <- curve_attese(counts_alpha)
rarefazione$Zone <- samdf[rarefazione$Sample, "Zone"]
rarefazione$SampleName <- samdf[rarefazione$Sample, "SampleName"]
fine_curve <- rarefazione |>
  group_by(Sample) |>
  slice_max(Depth, n = 1, with_ties = FALSE) |>
  ungroup()
p_rare <- ggplot(rarefazione, aes(Depth, Observed, group = Sample, colour = Zone)) +
  geom_line(linewidth = 1) +
  geom_point(size = 2.5) +
  geom_label_repel(data = fine_curve, aes(label = SampleName),
                   colour = "black", show.legend = FALSE,
                   max.overlaps = Inf, seed = 42) +
  scale_colour_manual(values = zone_colors) +
  labs(x = "Depth", y = "Expected observed ASVs",
       title = "Rarefaction Curves") + theme_bw()
print(p_rare)
ggsave(file.path(cartella_risultati, "03_rarefazione.png"), plot = p_rare,
       width = 10, height = 6, dpi = 150)
# Domanda: aumentando le reads, tutte le curve tendono a stabilizzarsi?

# @lab02 normalizzazione
# 7. Normalizzazione ----
# CSS (Cumulative Sum Scaling) ridimensiona i conteggi dei campioni.
# Per Bray-Curtis e PCoA utilizziamo i valori CSS log-trasformati.
# Non useremo i valori CSS per la richness o per le percentuali di reads.
metaseq <- phyloseq_to_metagenomeSeq(ps_clean)
quantile_css <- cumNormStat(metaseq)
metaseq <- cumNorm(metaseq, p = quantile_css)
css <- MRcounts(metaseq, norm = TRUE, log = TRUE)
css <- css[taxa_names(ps_clean), sample_names(ps_clean), drop = FALSE]
ps_css <- ps_clean
otu_table(ps_css) <- otu_table(css, taxa_are_rows = TRUE)

# Abbondanze relative calcolate separatamente sui conteggi non trasformati.
ps_relative <- transform_sample_counts(ps_clean, function(x) 100 * x / sum(x))

# @lab02 alfa
# 8. Diversità alfa ----
# Observed = numero di ASV rilevate; Shannon considera anche la distribuzione
# delle abbondanze. Entrambi risentono della profondità di sequenziamento.
alpha <- estimate_richness(ps_alpha, measures = c("Observed", "Shannon"))
alpha$Sample <- rownames(alpha)
alpha$Reads <- sample_sums(ps_alpha)[alpha$Sample]
alpha$SampleName <- samdf[alpha$Sample, "SampleName"]
alpha$Longitude <- samdf[alpha$Sample, "Longitude"]
alpha$Zone <- factor(samdf[alpha$Sample, "Zone"], levels = names(zone_colors))
print(alpha)
write.csv(alpha, file.path(cartella_risultati, "diversita_alfa.csv"), row.names = FALSE)

# La curva di smoothing e la banda di confidenza sono descrittive.
p_alpha <- ggplot(alpha, aes(Longitude, Observed)) +
  theme_bw() +
  theme(plot.title = element_text(hjust = 0.5), ggside.panel.scale.y = 0.4) +
  geom_point(aes(colour = Zone), alpha = 0.45) +
  scale_colour_manual(values = c(zone_colors, Observed = "black")) +
  ggside::geom_ysideboxplot(aes(x = Zone, y = Observed, colour = Zone),
                           orientation = "x") +
  ggside::scale_ysidex_discrete() +
  geom_smooth(aes(colour = "Observed"), linewidth = 1.5) +
  labs(y = "Richness")
print(p_alpha)
ggsave(file.path(cartella_risultati, "05_richness.png"), plot = p_alpha,
       width = 1600 / 150, height = 1000 / 150, dpi = 150)
# Domanda: la ricchezza cambia lungo il transetto? Considera le curve precedenti.

# @lab02 bray
# 9. Diversità beta: Bray-Curtis ----
# Calcoliamo Bray-Curtis sui profili log-CSS di ps_css.
bray <- phyloseq::distance(ps_css, method = "bray")
distanze <- as.matrix(bray)
print(round(distanze[1:4, 1:4], 3))
write.csv(distanze, file.path(cartella_risultati, "distanze_bray.csv"))

# @lab02 pcoa
# 10. PCoA del transetto ----
# La PCoA rappresenta in poche dimensioni le dissimilarita' tra i campioni.
# Ogni punto corrisponde a un campione; le distanze grafiche sono approssimate.
otu.ord <- ordinate(ps_css, method = "PCoA", distance = bray)
p_pcoa <- plot_ordination(ps_css, otu.ord, color = "Zone", axes = c(1, 2)) +
  scale_colour_manual(values = zone_colors) + geom_point(size = 3) +
  geom_text_repel(aes(label = SampleName), max.overlaps = Inf,
                  show.legend = FALSE, seed = 42) +
  labs(title = "Bray-Curtis (log-CSS)") + theme_bw()
print(p_pcoa)
ggsave(file.path(cartella_risultati, "06_pcoa_bray.png"), plot = p_pcoa,
       width = 10, height = 6, dpi = 150)
# Domanda: i campioni della stessa zona sono vicini? Il grafico da solo non è un test.

# @lab02 generi
# 11. Composizione della comunità a livello di genere ----
# Sommiamo le percentuali delle ASV appartenenti allo stesso genere.
# Le ASV non assegnate al genere rimangono nel denominatore.
mat_rel <- matrice_campioni(ps_relative)
mat_counts <- matrice_campioni(ps_clean)
mat_counts <- mat_counts[rownames(mat_rel), colnames(mat_rel), drop = FALSE]
tassonomia <- as(tax_table(ps_clean), "matrix")
genere <- trimws(as.character(tassonomia[colnames(mat_rel), "Genus"]))
genere[is.na(genere) | genere == ""] <- "Non assegnato"

genus_matrix <- rowsum(t(mat_rel), group = genere, reorder = TRUE)
data_glom <- as.data.frame(as.table(genus_matrix), stringsAsFactors = FALSE)
names(data_glom) <- c("Genus", "Sample", "Abundance")
data_glom$Zone <- factor(samdf[data_glom$Sample, "Zone"], levels = names(zone_colors))
ordine_campioni <- rownames(stazioni)[rownames(stazioni) %in% sample_names(ps_clean)]
data_glom$Sample <- factor(data_glom$Sample, levels = ordine_campioni)

# Individuiamo i 20 generi con maggiore abbondanza relativa media nei campioni.
medie_generi <- sort(rowMeans(genus_matrix), decreasing = TRUE)
topGenera <- head(setdiff(names(medie_generi), "Non assegnato"), 20)
# Usiamo la stessa famiglia di colori del materiale originale SEA4BLUE.
# Fissiamo il seed e riutilizziamo la palette nei due grafici.
nomi_generi <- sort(unique(data_glom$Genus))
colori_disponibili <- grDevices::colors()
colori_disponibili <- colori_disponibili[!grepl("gr(a|e)y", colori_disponibili)]
set.seed(42)
colori_generi <- setNames(sample(colori_disponibili, length(nomi_generi)), nomi_generi)
etichette_campioni <- setNames(samdf$SampleName, samdf$Sample)

p_comp <- ggplot(data_glom, aes(Sample, Abundance, fill = Genus)) +
  facet_grid(~Zone, scales = "free") +
  geom_col(position = "fill", width = 0.7) +
  scale_x_discrete(labels = etichette_campioni) +
  theme_grey() +
  theme(axis.text.x = element_text(angle = 90, vjust = 0.5, hjust = 1)) +
  labs(x = NULL, y = "Relative abundance", title = "All genera")
p_tutti <- p_comp + scale_fill_manual(values = colori_generi) +
  theme(legend.position = "none")
print(p_tutti)
ggsave(file.path(cartella_risultati, "08_composizione_tutti.png"), plot = p_tutti,
       width = 12, height = 6, dpi = 150)
# @lab02 top

# Tutti i generi restano nelle barre; la legenda mostra solo i 20 principali.
p_top <- p_comp +
  scale_fill_manual(values = colori_generi, breaks = topGenera) +
  labs(title = "Top genera")
print(p_top)
ggsave(file.path(cartella_risultati, "08_composizione_top20.png"), plot = p_top,
       width = 12, height = 6, dpi = 150)
write.csv(data_glom, file.path(cartella_risultati, "composizione_generi.csv"), row.names = FALSE)
# Domanda: quali gruppi cambiano maggiormente lungo il transetto?

# @lab02 marino
# 12. Biogeografia: esempio guidato con Marinobacter ----
# Usiamo il totale delle reads del campione dopo il filtraggio ecologico,
# non il totale delle sole ASV del genere selezionato.
totali <- rowSums(mat_counts)
selezione <- genere == "Marinobacter"
conteggi <- rowSums(mat_counts[, selezione, drop = FALSE])
ids <- names(totali)
tab_marino <- data.frame(Campione = ids, Taxon = "Marinobacter",
                         Abbondanza = 100 * conteggi[ids] / totali[ids],
                         Longitude = samdf[ids, "Longitude"],
                         Latitude = samdf[ids, "Latitude"], Zone = samdf[ids, "Zone"])
head(tab_marino)
primo <- ids[1]
100 * conteggi[primo] / totali[primo]
tab_marino$Abbondanza[1]
# @lab02 longitudine
p_marino <- ggplot(tab_marino, aes(Longitude, Abbondanza, colour = Zone)) +
  geom_point(size = 3) + scale_colour_manual(values = zone_colors) +
  labs(x = "Longitudine", y = "Abbondanza relativa (%)", colour = "Zona") + theme_bw()
print(p_marino)
ggsave(file.path(cartella_risultati, "10_marino_longitudine.png"), plot = p_marino,
       width = 9, height = 6, dpi = 150)

# @lab02 confronto
# 13. Esercizio: Prochlorococcus e confronto dei due taxa ----
# Ripeti l'analisi precedente per l'etichetta tassonomica Prochlorococcus MIT9313.
# Confronta le medie per zona e la distribuzione lungo il transetto.
# L'etichetta SILVA non dimostra l'identificazione dello specifico ceppo.
# Il blocco seguente è la soluzione guidata: prova prima autonomamente.
selezione_pro <- genere == "Prochlorococcus MIT9313"
conteggi_pro <- rowSums(mat_counts[, selezione_pro, drop = FALSE])
tab_pro <- data.frame(Campione = ids, Taxon = "Prochlorococcus MIT9313",
                      Abbondanza = 100 * conteggi_pro[ids] / totali[ids],
                      Longitude = samdf[ids, "Longitude"], Latitude = samdf[ids, "Latitude"],
                      Zone = samdf[ids, "Zone"])
biogeografia <- rbind(tab_marino, tab_pro)
dim(biogeografia)
riepilogo <- biogeografia |>
  group_by(Taxon, Zone) |>
  summarise(Media_percentuale = mean(Abbondanza),
            Campioni_con_reads = sum(Abbondanza > 0), .groups = "drop")
print(riepilogo)
write.csv(riepilogo, file.path(cartella_risultati, "biogeografia_per_zona.csv"), row.names = FALSE)
write.csv(biogeografia, file.path(cartella_risultati, "biogeografia.csv"), row.names = FALSE)

# @lab02 distribuzione
p_bio <- ggplot(biogeografia, aes(Longitude, Abbondanza, colour = Zone)) +
  geom_point(size = 3) + facet_wrap(~Taxon, scales = "free_y") +
  scale_colour_manual(values = zone_colors) +
  labs(x = "Longitudine", y = "Abbondanza relativa (%)", colour = "Zona") + theme_bw()
print(p_bio)
ggsave(file.path(cartella_risultati, "11_biogeografia_longitudine.png"), plot = p_bio,
       width = 9, height = 6, dpi = 150)

# @lab02 biomappa
p_biomappa <- ggplot() +
  geom_polygon(data = world, aes(long, lat, group = group), fill = "grey90", colour = "grey60") +
  geom_point(data = biogeografia, aes(Longitude, Latitude, size = Abbondanza, colour = Zone), alpha = 0.8) +
  facet_wrap(~Taxon) + scale_size_area(max_size = 9, name = "Abbondanza relativa (%)") +
  scale_colour_manual(values = zone_colors) +
  coord_quickmap(xlim = c(-85, -5), ylim = c(20, 45)) +
  labs(x = "Longitudine", y = "Latitudine", colour = "Zona") + theme_bw()
print(p_biomappa)
ggsave(file.path(cartella_risultati, "12_biogeografia_mappa.png"), plot = p_biomappa,
       width = 11, height = 6, dpi = 150)

# Descrivi le distribuzioni osservate, proponi un'ipotesi ecologica e un limite.
# Le percentuali di reads non sono necessariamente percentuali di cellule.

# @lab02 rda
# 14. RDA (Redundancy Analysis) ----
# Analizziamo la relazione tra composizione delle comunità, longitudine e richness.
# L'analisi è esplorativa: richness e composizione derivano dagli stessi dati.
# Riutilizziamo i profili log-CSS della PCoA senza ulteriori trasformazioni.
mat_rda <- matrice_campioni(ps_css)
md_rda <- samdf[rownames(mat_rda), , drop = FALSE]
md_rda$Richness <- alpha$Observed[match(rownames(mat_rda), alpha$Sample)]

rda_sea4blue <- vegan::rda(mat_rda ~ Longitude + Richness, data = md_rda)
print(rda_sea4blue)
# Rappresentiamo campioni e variabili esplicative con la stessa scala.
arrowmat <- vegan::scores(rda_sea4blue, display = "bp", scaling = 2)
arrowdf <- data.frame(labels = rownames(arrowmat), arrowmat)
arrowhead <- grid::arrow(length = grid::unit(0.05, "npc"))

p_rda <- plot_ordination(ps_css, rda_sea4blue, color = "Zone") +
  theme_bw() +
  geom_text_repel(aes(label = SampleName, color = Zone),
                  max.overlaps = Inf, show.legend = FALSE, seed = 42,
                  point.size = 4, point.padding = 0.6, box.padding = 0.5,
                  min.segment.length = 0, force = 3, max.time = 3) +
  geom_point(size = 4) +
  scale_color_manual(values = zone_colors) +
  geom_segment(data = arrowdf, inherit.aes = FALSE,
               aes(x = 0, y = 0, xend = RDA1, yend = RDA2),
               colour = "black", arrow = arrowhead, linewidth = 1) +
  geom_text(data = arrowdf, inherit.aes = FALSE,
            aes(x = 1.7 * RDA1, y = 1.7 * RDA2, label = labels), size = 4)
print(p_rda)
ggsave(file.path(cartella_risultati, "09_rda.png"), plot = p_rda,
       width = 10, height = 6, dpi = 150)

# @lab02 fine
# 15. Salvataggio dei risultati ----
writeLines(capture.output(sessionInfo()), file.path(cartella_risultati, "sessione_R.txt"))
chiudi_grafici()
message("Risultati LAB02 salvati in ", cartella_risultati)
