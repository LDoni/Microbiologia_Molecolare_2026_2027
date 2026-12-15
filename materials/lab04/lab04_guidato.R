# LAB04 - Alla ricerca di un batteriofago
# Apri Microbiologia_Molecolare.Rproj nella cartella principale del corso.
# Salva subito una copia in results/lab04/lab04_appunti.R.
# Esegui una riga o un piccolo blocco con Ctrl+Invio, seguendo la pagina.
# I dati del fascicolo sono descritti in caso/PROVENIENZA.md.
# Lo script usa R base e ggplot2. Non esegue un'annotazione genomica.

# Mantieni le cartelle di output della guida. Leggi ogni report dopo il relativo comando.
# @lab04 avvio
# 01 - Caricamento dei pacchetti ----
library(ggplot2)
getwd()

# @lab04 screening
# 02A - Importazione dei dati dello screening ----
screening <- read.csv("materials/lab04/phage_screening.csv")
head(screening)
dim(screening)
str(screening)

# @lab04 frequenze
table(screening$collection)
table(screening$screening_result)
prop.table(table(screening$screening_result)) * 100

# @lab04 candidati
candidati <- subset(screening, screening_result == "Positive")
candidati

# @lab04 richiesta
if (!exists("lab04_output", inherits = FALSE)) {
  lab04_output <- "results/lab04"
}
dir.create(lab04_output, recursive = TRUE, showWarnings = FALSE)
write.csv(
  candidati,
  file.path(lab04_output, "candidati.csv"),
  row.names = FALSE
)

# @lab04 piastre
# 02B - Importazione dei dati delle piastre ----
placche <- read.csv("materials/lab04/caso/placche_B01.csv")
esiti <- read.csv("materials/lab04/caso/risposte_ospiti.csv", row.names = 1)
placche

# @lab04 genomi
# 03 - Annotazione funzionale dei genomi fagici ----
# Prima esegui phage-annotate nel terminale.
if (!exists("lab04_output_phages", inherits = FALSE)) {
  lab04_output_phages <- "results/lab04/annotazione_fagi"
}
if (!file.exists(file.path(lab04_output_phages, "referto_genomi.csv"))) {
  stop(paste0("Manca il referto dei fagi in ", lab04_output_phages,
              ". Esegui prima nel terminale Linux:\n",
              "phage-annotate -i materials/lab04/genomes/phages -o ",
              shQuote(lab04_output_phages)), call. = FALSE)
}
genomi <- read.csv(file.path(lab04_output_phages, "referto_genomi.csv"))
genomi

# @lab04 funzioni
# 04 - Composizione funzionale dei genomi ----
# I profili X, Y e Z sono indipendenti dai dati delle piastre.
funzioni <- read.csv(
  file.path(lab04_output_phages, "phage_functional_summary.csv"),
  row.names = 1, check.names = FALSE
)
funzioni
colSums(funzioni)

# @lab04 percentuali
percentuali <- prop.table(as.matrix(funzioni), margin = 2) * 100
round(percentuali, 1)
colSums(percentuali)

# @lab04 composizione
disegna_composizione <- function() {
  barplot(
    percentuali,
    col = rainbow(nrow(percentuali), s = 0.6, v = 0.85),
    border = "white",
    legend.text = rownames(percentuali),
    args.legend = list(x = "topright", cex = 0.75, bty = "n"),
    xlim = c(0, 7.5), ylim = c(0, 100),
    ylab = "CDS (%)",
    main = "Composizione funzionale dei genomi fagici"
  )
}
if (interactive()) disegna_composizione()
png(file.path(lab04_output, "composizione_funzionale.png"),
    width = 10, height = 6, units = "in", res = 150)
disegna_composizione()
dev.off()

# @lab04 esiti
# 05 - Analisi degli esiti delle piastre ----
# 1 = placche osservate, 0 = nessuna placca osservata.
esiti
dim(esiti)

# @lab04 celle
esiti["B01", "PB"]
esiti["B02", "PB"]
esiti$PB

# @lab04 soluzione
esiti["B04", "PB"]
esiti["B03", ]

# @lab04 totali
colSums(esiti)

# @lab04 mappa
placche_lunghe <- stack(esiti)
placche_lunghe$Isolato <- rep(rownames(esiti), times = ncol(esiti))

mappa_esiti <- ggplot(placche_lunghe, aes(x = ind, y = Isolato)) +
  geom_tile(aes(fill = factor(values)), color = "white", linewidth = 1) +
  geom_text(aes(label = values), size = 5) +
  scale_fill_manual(values = c("0" = "#edf2f7", "1" = "#63c6bb"),
                    labels = c("0 · Non osservate", "1 · Osservate")) +
  scale_y_discrete(limits = rev(rownames(esiti))) +
  labs(x = "Fago", y = "Isolato", fill = "Placche") +
  theme_minimal(base_size = 14)
if (!interactive() && dev.cur() == 1) pdf(NULL)
print(mappa_esiti)
ggsave(file.path(lab04_output, "mappa_esiti.png"), plot = mappa_esiti,
       width = 7, height = 5, dpi = 150)

# @lab04 difese
# 06 - Analisi dei sistemi di difesa ----
# Prima esegui defense-scan nel terminale. Qui 1 indica un sistema segnalato.
if (!exists("lab04_output_bacteria", inherits = FALSE)) {
  lab04_output_bacteria <- "results/lab04/annotazione_batteri"
}

if (!file.exists(file.path(lab04_output_bacteria, "difese_ospiti.csv"))) {
  stop(paste0("Manca il referto dei batteri in ", lab04_output_bacteria,
              ". Esegui prima nel terminale Linux:\n",
              "defense-scan -i materials/lab04/genomes/bacteria -o ",
              shQuote(lab04_output_bacteria)), call. = FALSE)
}
difese <- read.csv(file.path(lab04_output_bacteria, "difese_ospiti.csv"), row.names = 1)
difese

# @lab04 confronto
difese["B02", ]
difese["B04", ]
esiti["B02", "PB"]
esiti["B04", "PB"]

# @lab04 pannello
difese <- difese[rownames(esiti), ]
pannello <- cbind(esiti, difese)
names(pannello) <- c("PA", "PB", "PC", "CRISPR-Cas", "R-M")
dati <- stack(pannello)
dati$Isolato <- rep(rownames(pannello), times = ncol(pannello))
dati$Fonte <- ifelse(dati$ind %in% names(esiti), "Piastre", "Referto")
dati$Chiave <- paste(dati$Fonte, dati$values)
head(dati)

# @lab04 grafico
colori <- c("Piastre 0" = "#E5F4F1", "Piastre 1" = "#63C6BB",
            "Referto 0" = "#FFF2DB", "Referto 1" = "#F5AE52")

grafico_referti <- ggplot(dati, aes(x = ind, y = Isolato)) +
  geom_tile(aes(fill = Chiave), color = "white", linewidth = 1) +
  geom_text(aes(label = values), size = 5) +
  facet_grid(~Fonte, scales = "free_x", space = "free_x") +
  scale_fill_manual(
    values = colori, breaks = names(colori),
    labels = c("0 · Placche non osservate", "1 · Placche osservate",
               "0 · Sistema non segnalato", "1 · Sistema segnalato")
  ) +
  scale_y_discrete(limits = rev(rownames(pannello))) +
  labs(x = NULL, y = "Isolato", fill = NULL) +
  guides(fill = guide_legend(ncol = 2)) +
  theme_minimal(base_size = 13) +
  theme(legend.position = "bottom")
print(grafico_referti)
ggsave(file.path(lab04_output, "grafico_referti.png"), plot = grafico_referti,
       width = 10, height = 5, dpi = 150)

# @lab04 b03
# 07 - Discussione dei risultati ----
esiti["B03", ]
genomi

# @lab04 b04
esiti["B04", ]
# Distingui le osservazioni dalle annotazioni. Quale dato manca per B05?
