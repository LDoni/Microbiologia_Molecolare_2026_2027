# LAB02 | Apri Microbiologia_Molecolare.Rproj e procedi con Ctrl+Invio.

# 1A. R e RStudio ----

2 + 3
getwd()

# 1B. Creazione di uno script R ----

dir.create("results/lab02", recursive = TRUE, showWarnings = FALSE)

# 1C. Oggetti, assegnazioni e funzioni ----

# Numero di reads
reads <- 120
reads
reads / 2

reads <- 180
reads

round(3.14159, digits = 2)

# 1D. Documentazione delle funzioni ----

?round
help("round")

# 1E. Vettori e abbondanze relative ----

taxa <- c("Alteromonas", "Marinobacter", "Prochlorococcus")
reads <- c(120, 90, 150)
taxa[2]
reads[2]

sum(reads)
mean(reads)
length(reads)

percentuali <- 100 * reads / sum(reads)
percentuali
sum(percentuali)

doppie <- 2 * reads
sum(doppie)
100 * doppie / sum(doppie)

# 1F. Dal data frame al primo grafico ----

comunita <- data.frame(
  taxon = taxa,
  reads = reads,
  percentuale = percentuali
)
comunita

comunita$reads
comunita[2, "percentuale"]
comunita$reads > 100
comunita[comunita$reads > 100, ]

barplot(
  comunita$percentuale,
  names.arg = comunita$taxon,
  ylab = "Abbondanza relativa (%)"
)

# 1G. I pacchetti di R e il primo grafico con ggplot2 ----

library(ggplot2)

ggplot(comunita, aes(x = taxon, y = percentuale)) +
  geom_col()

# 1H. Importazione e selezione dei dati ----

file.exists("data-curation/lab02/sequencing_depth.csv")
campioni <- read.csv("data-curation/lab02/sequencing_depth.csv")
dim(campioni)
head(campioni, 3)
str(campioni)
names(campioni)

campioni[1:3, c("sample_id", "reads", "Zone")]
controlli <- campioni[campioni$sample_type == "Control", ]
controlli[, c("sample_id", "SampleName", "reads")]

ambientali <- campioni[campioni$sample_type == "Environmental", ]
nrow(ambientali)
table(ambientali$Zone)

# 1I. Valori mancanti ----

is.na(campioni$Zone)
sum(is.na(campioni$Zone))

# 1J. Confrontare la profondità di sequenziamento ----

primi_tre <- campioni[1:3, ]
barplot(primi_tre$reads, names.arg = primi_tre$sample_id,
        ylab = "Reads", col = "steelblue")

altri_tre <- campioni[4:6, ]
barplot(altri_tre$reads, names.arg = altri_tre$sample_id,
        ylab = "Reads", col = "darkcyan")

# Dalle tabelle di AmpWrap a phyloseq ----

# Salva il lavoro e riavvia R da Session > Restart R prima di SEA4BLUE.

library(phyloseq)
ps <- readRDS("materials/Sea4Blue/phyloseq.rds")
ps
nsamples(ps)
ntaxa(ps)

head(sample_data(ps))
head(tax_table(ps))
taxa_are_rows(ps)
head(otu_table(ps)[, 1:6])

otu_table(ps)["sa1", "ASV1"]
tax_table(ps)["ASV1", "Genus"]
sample_data(ps)["sa1", "Zone"]

# Preparare i grafici e le analisi ----

library(ggplot2)
library(dplyr)
library(maps)
library(ggrepel)
library(ggside)
library(metagenomeSeq)
library(vegan)
source("materials/Sea4Blue/biostatistics_helpers.R")
zone_colors <- c(ANW = "#4280fc", ANC = "#ffb452", ANE = "#f7170a")

# Mappa del transetto ----

# Convertiamo il metadata in tabella
samdf <- as.data.frame(sample_data(ps))

# I due controlli non hanno coordinate. Li escludiamo solo dalla mappa.
samdf <- samdf[complete.cases(samdf$Longitude, samdf$Latitude), ]

# Ordiniamo i campioni lungo il transetto
samdf <- samdf[order(samdf$NavigationDay), ]

# Recuperiamo la mappa del mondo
world <- map_data("world")

# Disegniamo il transetto
ggplot() +
  geom_polygon(
    data = world,
    aes(x = long, y = lat, group = group),
    fill = "grey90",
    color = "grey60"
  ) +
  geom_path(
    data = samdf,
    aes(x = Longitude, y = Latitude, group = 1),
    color = "black",
    linewidth = 1
  ) +
  geom_point(
    data = samdf,
    aes(x = Longitude, y = Latitude, color = Zone),
    size = 3
  ) +
  coord_quickmap(xlim = c(-85, -5), ylim = c(20, 45)) +
  labs(x = "Longitudine", y = "Latitudine", color = "Zona") +
  theme_minimal()

# Profondità di sequenziamento e rarefaction curves ----

# Usiamo i conteggi grezzi per stimare la profondità di sequenziamento
depth_df <- data.frame(
  Sample = sample_names(ps),
  Reads = sample_sums(ps),
  Zone = sample_data(ps)$Zone,
  SampleName = sample_data(ps)$SampleName
)

# Un controllo rapido della libreria
ggplot(depth_df, aes(x = reorder(SampleName, Reads), y = Reads, fill = Zone)) +
  geom_col(width = 0.8) +
  coord_flip() +
  scale_fill_manual(values = zone_colors, na.translate = FALSE) +
  labs(x = NULL, y = "Reads", title = "Library size") +
  theme_bw()

# Fissiamo il seed per rendere riproducibile il downsampling
set.seed(42)

# Prepariamo i dati filtrati e normalizzati
biostat <- prepare_biostatistics_ps(ps)
ps_clean <- biostat$ps_clean

# Teniamo solo i campioni con zona assegnata
ps_rarefaction <- ps_clean

# Calcoliamo le curve con la funzione helper
rarefaction_curve_data <- calculate_rarefaction_curves(
  ps_rarefaction,
  c("Observed"),
  rep(c(1, 10, 100, 1000, 1:100 * 10000), each = 10)
)

# Riassumiamo i valori per il grafico
rarefaction_curve_data_summary <- plyr::ddply(
  rarefaction_curve_data,
  c("Depth", "Sample", "Measure"),
  summarise,
  Alpha_diversity_mean = mean(Alpha_diversity),
  Alpha_diversity_sd = sd(Alpha_diversity)
)
rarefaction_curve_data_summary_verbose <- merge(
  rarefaction_curve_data_summary,
  data.frame(sample_data(ps_rarefaction)),
  by.x = "Sample",
  by.y = "row.names"
)

# Disegniamo le curve colorandole per zona
ggplot(
  data = rarefaction_curve_data_summary_verbose,
  aes(x = Depth, y = Alpha_diversity_mean, group = Sample, color = Zone)
) +
  geom_line(linewidth = 1) +
  geom_point(size = 2.5) +
  geom_label_repel(
    data = rarefaction_curve_data_summary_verbose |>
      dplyr::group_by(Sample) |>
      dplyr::filter(Alpha_diversity_mean == max(Alpha_diversity_mean)),
    aes(label = SampleName),
    color = "black",
    show.legend = FALSE
  ) +
  scale_color_manual(values = zone_colors) +
  labs(x = "Profondità", y = "ASV osservate", title = "Rarefaction Curves") +
  theme_bw()

# Normalizzazione ----

# Recuperiamo gli oggetti prodotti dalla funzione helper
ps_css <- biostat$ps_css
ps_css_round <- biostat$ps_css_round

# Manteniamo i nomi usati nei blocchi successivi
phyloseq_obj <- ps_clean
phyloseq_obj_css <- ps_css
phyloseq_obj_css_round <- ps_css_round

# Alpha diversity ----

# Arrotondiamo i conteggi normalizzati per la richness
phyloseq_obj_css_round <- phyloseq_obj_css
otu_table(phyloseq_obj_css_round) <- round(otu_table(phyloseq_obj_css), digits = 0)

# Calcoliamo la richness osservata
p1 <- plot_richness(
  phyloseq_obj_css_round,
  x = "Longitude",
  color = "Zone",
  measures = c("Observed")
)

# Ordiniamo le zone come nel corso
newSTorder <- c("ANW", "ANC", "ANE")
p1$data$Zone <- factor(as.character(p1$data$Zone), levels = newSTorder)

# Disegno finale
ggplot(p1$data, aes(Longitude, value)) +
  theme_bw() +
  theme(plot.title = element_text(hjust = 0.5), ggside.panel.scale.y = 0.4) +
  geom_point(aes(colour = Zone), alpha = 0.45) +
  scale_color_manual(values = c(zone_colors, Observed = "black")) +
  geom_ysideboxplot(aes(x = Zone, y = value, colour = Zone), orientation = "x") +
  scale_ysidex_discrete() +
  geom_smooth(aes(colour = variable), linewidth = 1.5) +
  ylab("Richness")

# Salviamo la richness nei metadata: ci servirà dopo
sample_data(phyloseq_obj_css)$Richness <- p1$data$value

# Quanto sono diverse due comunità? ----

A <- c(50, 30, 20)
B <- c(45, 35, 20)
C <- c(5, 5, 90)
sum(abs(B - C)) / (sum(B) + sum(C))

# Dalle distanze alla PCoA del transetto ----

# Calcoliamo l'ordinamento Bray-Curtis
otu.ord <- ordinate(phyloseq_obj_css, "PCoA", distance = "bray")

# Disegniamo la PCoA con le etichette
plot_ordination(phyloseq_obj_css, otu.ord, color = "Zone", axes = c(1, 2)) +
  scale_color_manual(values = zone_colors) +
  geom_point(size = 3) +
  geom_text_repel(aes(label = SampleName), max.overlaps = Inf, show.legend = FALSE) +
  labs(title = "Beta Diversity based on Bray-Curtis") +
  theme_bw()

# Composizione della comunità ----

# Usiamo una funzione helper per preparare la composizione
comp <- prepare_composition_data(phyloseq_obj_css, top_n = 20)
data_glom <- comp$data_glom
topGenera <- comp$topGenera
color <- comp$color

# Barplot di tutti i generi
ggplot(data = data_glom, aes(x = Sample, y = Abundance, fill = Genus)) +
  facet_grid(~Zone, scales = "free") +
  geom_bar(stat = "identity", position = "fill", width = 0.7) +
  scale_fill_manual(values = sample(color, length(unique(data_glom$Genus)))) +
  theme(axis.text.x = element_text(angle = 90, vjust = 0.5, hjust = 1), legend.position = "none")

# Stesso grafico, ma con i top genera evidenziati
ggplot(data = data_glom, aes(x = Sample, y = Abundance, fill = Genus)) +
  facet_grid(~Zone, scales = "free") +
  geom_bar(stat = "identity", position = "fill", width = 0.7) +
  scale_fill_manual(values = sample(color, length(unique(data_glom$Genus))), breaks = topGenera) +
  theme(axis.text.x = element_text(angle = 90, vjust = 0.5, hjust = 1))

# Analisi di ridondanza (RDA) ----

# Prepariamo la tabella minima della richness e calcoliamo la RDA con un helper
alpha_df <- data.frame(Sample = p1$data$samples, Observed = p1$data$value)
rda_data <- prepare_rda_data(phyloseq_obj_css_round, alpha_df)
RDA <- rda_data$RDA
arrowdf <- rda_data$arrowdf

# Primo grafico: campioni colorati per zona
p2 <- plot_ordination(phyloseq_obj_css, RDA, color = "Zone") +
  theme_bw() +
  geom_text_repel(aes(label = SampleName, color = Zone), max.overlaps = Inf, show.legend = FALSE) +
  geom_point(size = 4) +
  scale_color_manual(values = zone_colors)

# Aggiungiamo le frecce delle variabili esplicative
arrowhead <- grid::arrow(length = grid::unit(0.05, "npc"))

p2 +
  geom_segment(
    aes(xend = RDA1, yend = RDA2, x = 0, y = 0),
    data = arrowdf,
    inherit.aes = FALSE,
    color = "black",
    arrow = arrowhead,
    linewidth = 1
  ) +
  geom_text(
    aes(x = 1.7 * RDA1, y = 1.7 * RDA2, label = labels),
    data = arrowdf,
    inherit.aes = FALSE,
    size = 4
  )

# Esempio guidato con *Marinobacter* ----

totali <- sample_sums(ps_clean)
marino <- subset_taxa(ps_clean, Genus == "Marinobacter")
conteggi <- sample_sums(marino)
campioni <- names(totali)
metadata <- as.data.frame(sample_data(ps_clean))

tab_marino <- data.frame(
  Campione = campioni,
  Taxon = "Marinobacter",
  Abbondanza = 100 * conteggi[campioni] / totali,
  Longitude = metadata[campioni, "Longitude"],
  Latitude = metadata[campioni, "Latitude"],
  Zone = metadata[campioni, "Zone"]
)
head(tab_marino)

primo <- campioni[1]
100 * conteggi[primo] / totali[primo]
tab_marino$Abbondanza[1]
ggplot(tab_marino, aes(x = Longitude, y = Abbondanza, color = Zone)) +
  geom_point(size = 3) +
  scale_color_manual(values = zone_colors) +
  theme_bw()

# Consegna ----

pro <- subset_taxa(ps_clean, Genus == "Prochlorococcus MIT9313")
conteggi_pro <- sample_sums(pro)
tab_pro <- data.frame(
  Campione = campioni,
  Taxon = "Prochlorococcus MIT9313",
  Abbondanza = 100 * conteggi_pro[campioni] / totali,
  Longitude = metadata[campioni, "Longitude"],
  Latitude = metadata[campioni, "Latitude"],
  Zone = metadata[campioni, "Zone"]
)
biogeografia <- rbind(tab_marino, tab_pro)
dim(biogeografia)

# Tabella riassuntiva per zona
biogeografia |>
  dplyr::group_by(Taxon, Zone) |>
  dplyr::summarise(
    Media_percentuale = mean(Abbondanza),
    Campioni_con_reads = sum(Abbondanza > 0),
    .groups = "drop"
  )

# Andamento lungo la longitudine
ggplot(biogeografia, aes(x = Longitude, y = Abbondanza, color = Zone)) +
  geom_point(size = 3) +
  facet_wrap(~Taxon, scales = "free_y") +
  scale_color_manual(values = zone_colors) +
  labs(x = "Longitudine", y = "Abbondanza relativa (%)", color = "Zona") +
  theme_bw()

# Posizione dei campioni e abbondanza relativa sulla mappa
world <- map_data("world")
ggplot() +
  geom_polygon(
    data = world,
    aes(x = long, y = lat, group = group),
    fill = "grey90",
    color = "grey60"
  ) +
  geom_point(
    data = biogeografia,
    aes(x = Longitude, y = Latitude, size = Abbondanza, color = Zone),
    alpha = 0.8
  ) +
  facet_wrap(~Taxon) +
  scale_size_area(max_size = 9, name = "Abbondanza relativa (%)") +
  scale_color_manual(values = zone_colors) +
  coord_quickmap(xlim = c(-85, -5), ylim = c(20, 45)) +
  labs(x = "Longitudine", y = "Latitudine", color = "Zona") +
  theme_bw()
