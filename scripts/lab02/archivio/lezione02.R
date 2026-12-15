# LAB02 - R e il microbioma atlantico
# Apri Microbiologia_Molecolare.Rproj, nella radice del corso.
# Salva una copia di questo script in results/lab02/lezione02.R.
# Esegui una sezione per volta con Ctrl+Invio; le domande sono commenti.

# 1. R, oggetti e tabelle --------------------------------------------------
getwd()
file.exists("data-curation/lab02/sequencing_depth.csv")
dir.create("results/lab02", recursive = TRUE, showWarnings = FALSE)

2 + 3
reads <- 120
reads
reads / 2
reads <- 180
reads

reads_demo <- c(120, 90, 150)
reads_demo
reads_demo[2]
sum(reads_demo)
mean(reads_demo)
length(reads_demo)
# PRATICA: calcola 100 * reads_demo / sum(reads_demo).
# PRATICA: cambia il secondo valore in 180 e prevedi la nuova media.
# Ripristina reads_demo prima di proseguire.

mini <- data.frame(
  campione = c("A", "B", "C"),
  reads = reads_demo
)
mini
mini$reads
mini[2, "reads"]
mini$reads > 100
mini[mini$reads > 100, ]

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
sum(is.na(campioni$Zone))

primi_tre <- campioni[1:3, ]
barplot(primi_tre$reads, names.arg = primi_tre$sample_id,
        ylab = "Reads nella tabella", col = "steelblue")
# PRATICA: crea un grafico per le righe 4:6 e trova il valore più alto.
# PRATICA: leggi le righe dei due controlli, senza cancellarle da campioni.

# 2. Il dataset SEA4BLUE ---------------------------------------------------
library(phyloseq)
library(vegan)
source("scripts/lab02/archivio/funzioni_sea4blue.R")
ps <- readRDS("materials/Sea4Blue/phyloseq.rds")
nsamples(ps)
ntaxa(ps)
metadata <- data.frame(sample_data(ps))
metadata[c("sa1", "sa9", "sa16", "sa17"),
         c("SampleName", "NavigationDay", "Date", "Zone")]
# PRATICA: sa9 ha giorno di navigazione 4. La data è coerente con sa1?
# Mantieni i dati originali: il registro va verificato, non corretto a intuito.

ps_clean <- filtra_sea4blue(ps)
nsamples(ps_clean)
ntaxa(ps_clean)

# 3. Ricchezza, Shannon e composizione ------------------------------------
ps_counts <- conteggi_ambientali(ps)
alpha <- estimate_richness(ps_counts, measures = c("Observed", "Shannon"))
alpha[c("sa4", "sa6"), ]
composizione <- read.csv("data-curation/lab02/genus_composition_top12.csv")
alteromonas <- composizione[composizione$genus_plot == "Alteromonas", ]
alteromonas$percentuale <- 100 * alteromonas$relative_abundance
alteromonas[alteromonas$Sample == "sa4", c("Sample", "percentuale")]
# PRATICA: ripeti per sa6. Compila ricchezza, Shannon e % Alteromonas.

# 4. Distanze e ordinamento ------------------------------------------------
comunita <- matrice_relativa(ps_clean)
dim(comunita)
rowSums(comunita)
bray <- vegdist(comunita, method = "bray")
distanze <- as.matrix(bray)
round(distanze["sa4", c("sa6", "sa1")], 3)
ord <- cmdscale(bray, k = 2, eig = TRUE, add = TRUE)
metadata <- data.frame(sample_data(ps_clean))
metadata <- metadata[rownames(comunita), , drop = FALSE]
disegna_pcoa(ord, metadata)
# PRATICA: scegli una coppia dal grafico, prevedi la distanza e leggila.
# Il segno degli assi può cambiare senza cambiare le relazioni tra punti.

# 5. Confrontare le zone --------------------------------------------------
set.seed(42)
permanova <- adonis2(bray ~ Zone, data = metadata,
                    permutations = 999, by = "terms")
permanova
dispersione <- betadisper(bray, group = metadata$Zone)
set.seed(42)
test_dispersione <- permutest(dispersione, permutations = 999)
test_dispersione
# PRATICA: annota R2, p PERMANOVA e p di dispersione.
# Scrivi due frasi sull'associazione osservata e una cosa che non conclude.

# 6. Salvare il lavoro ----------------------------------------------------
write.csv(alpha, "results/lab02/diversita_alfa.csv")
pdf("results/lab02/pcoa_sea4blue.pdf", width = 8, height = 6)
disegna_pcoa(ord, metadata)
dev.off()
writeLines(capture.output(sessionInfo()), "results/lab02/sessione_R.txt")
# Salva anche lo script con Ctrl+S. Gli oggetti in Environment non lo sostituiscono.
