# LAB04 - Un fago per questo batterio?
# Apri Microbiologia_Molecolare.Rproj nella cartella principale del corso.
# Salva subito una copia in results/lab04/lab04_appunti.R.
# Esegui una riga o un piccolo blocco con Ctrl+Invio, seguendo la pagina.
# I dati del fascicolo sono descritti in caso/PROVENIENZA.md.
# Lo script usa R base e ggplot2. Non esegue un'annotazione genomica.

# CARTELLE DEGLI OUTPUT
# Usa i comandi Linux della pagina prima delle sezioni 2 e 4.
# Se scegli un altro nome dopo -o, aggiorna qui la cartella corrispondente.
if (!exists("lab04_output_phages", inherits = FALSE)) {
  lab04_output_phages <- "results/lab04/annotazione_fagi"
}
if (!exists("lab04_output_bacteria", inherits = FALSE)) {
  lab04_output_bacteria <- "results/lab04/annotazione_batteri"
}

# 1. LE IMMAGINI E LA LORO TABELLA
getwd()
placche <- read.csv("materials/lab04/caso/placche_B01.csv")
placche
# Ritrova nella tabella il preparato PB e confrontalo con la figura.

# 2. IL REFERTO DELL'ANNOTAZIONE DEI FAGI
# Nel terminale Linux, dopo l'attivazione dell'ambiente:
# phage-annotate -i materials/lab04/genomes/phages -o results/lab04/annotazione_fagi
# Torna qui soltanto quando il programma ha scritto i risultati.
if (!file.exists(file.path(lab04_output_phages, "referto_genomi.csv"))) {
  stop(paste0("Manca il referto dei fagi in ", lab04_output_phages,
              ". Esegui prima nel terminale Linux:\n",
              "phage-annotate -i materials/lab04/genomes/phages -o ",
              shQuote(lab04_output_phages)), call. = FALSE)
}
genomi <- read.csv(file.path(lab04_output_phages, "referto_genomi.csv"))
genomi
# Confronta PA e PB: quale informazione si aggiunge alle placche?

# 3. LO STESSO FAGO, ALTRI ISOLATI
esiti <- read.csv("materials/lab04/caso/risposte_ospiti.csv", row.names = 1)
esiti
dim(esiti)
# row.names = 1 usa la prima colonna del file come nome delle righe.
# La tabella ha quattro isolati sulle righe e tre fagi sulle colonne.

esiti["B01", "PB"]
esiti["B02", "PB"]
esiti$PB
# [riga, colonna] seleziona una cella; $PB seleziona tutta la colonna.

# PROVA TU: leggi PB su B04, poi tutti i fagi su B03.
# Modifica una delle righe precedenti e scrivi la tua riga qui.

barplot(esiti$PB, names.arg = rownames(esiti),
        ylim = c(0, 1), yaxp = c(0, 1, 1),
        col = "steelblue", ylab = "Placche osservate: 1 = sì, 0 = no",
        main = "PB sui quattro isolati")
sum(esiti$PB)
# Salva il grafico con Plots > Export > Save as Image.
# Destinazione: results/lab04/risposta_PB.png.
# Prova a cambiare il titolo e riesegui tutto il blocco barplot(...).

# CONFRONTO: duplica il blocco del grafico e cambia $PB con $PC.
# Aggiorna il titolo e salva results/lab04/risposta_PC.png.
# Quale isolato ha un esito positivo con PC e negativo con PB?

library(ggplot2)
esiti <- read.csv("materials/lab04/caso/risposte_ospiti.csv", row.names = 1)
totali <- data.frame(Fago = names(esiti), Positivi = colSums(esiti))
totali

grafico_totali <- ggplot(totali, aes(x = Fago, y = Positivi)) +
  geom_col(width = 0.55, fill = "#176B80") +
  geom_text(aes(label = Positivi), vjust = -0.5, size = 5) +
  scale_y_continuous(breaks = 0:nrow(esiti), limits = c(0, nrow(esiti)),
                     expand = expansion(mult = c(0, 0.1))) +
  labs(y = "Isolati con placche", x = "Fago") +
  theme_minimal(base_size = 14)
print(grafico_totali)

library(ggplot2)
placche_lunghe <- stack(esiti)
placche_lunghe$Isolato <- rep(rownames(esiti), times = ncol(esiti))

mappa_esiti <- ggplot(placche_lunghe, aes(x = ind, y = Isolato)) +
  geom_tile(aes(fill = factor(values)), color = "white", linewidth = 1) +
  geom_text(aes(label = values), size = 5) +
  scale_fill_manual(values = c("0" = "#edf2f7", "1" = "#63c6bb"),
                    labels = c("Assenti", "Presenti")) +
  scale_y_discrete(limits = rev(rownames(esiti))) +
  labs(x = "Fago", y = "Isolato", fill = "Placche") +
  theme_minimal(base_size = 14)
print(mappa_esiti)

# 4. IL REFERTO DEI SISTEMI DI DIFESA
# Nel terminale Linux:
# defense-scan -i materials/lab04/genomes/bacteria -o results/lab04/annotazione_batteri
if (!file.exists(file.path(lab04_output_bacteria, "difese_ospiti.csv"))) {
  stop(paste0("Manca il referto dei batteri in ", lab04_output_bacteria,
              ". Esegui prima nel terminale Linux:\n",
              "defense-scan -i materials/lab04/genomes/bacteria -o ",
              shQuote(lab04_output_bacteria)), call. = FALSE)
}
difese <- read.csv(file.path(lab04_output_bacteria, "difese_ospiti.csv"), row.names = 1)
difese
# Qui 1/0 significano sistema rilevato/non rilevato nel referto.
# Nella tabella esiti significavano invece placche osservate/non osservate.

difese["B02", ]
difese["B04", ]
esiti["B02", "PB"]
esiti["B04", "PB"]

confronto <- data.frame(
  Isolato = rownames(esiti),
  PB = esiti$PB,
  CRISPR = difese[rownames(esiti), "CRISPR_Cas"]
)
confronto

grafico_difese <- ggplot(confronto, aes(x = Isolato, y = PB)) +
  geom_point(aes(shape = factor(CRISPR)), size = 5, color = "#155476") +
  scale_shape_manual(values = c("0" = 1, "1" = 16),
                     labels = c("Non rilevato", "Rilevato")) +
  scale_y_continuous(breaks = c(0, 1), labels = c("Assenti", "Presenti"),
                     limits = c(-0.2, 1.2)) +
  labs(y = "Placche con PB", shape = "CRISPR-Cas") +
  theme_minimal(base_size = 14)
print(grafico_difese)

library(ggplot2)
esiti <- read.csv("materials/lab04/caso/risposte_ospiti.csv", row.names = 1)
difese <- read.csv(file.path(lab04_output_bacteria, "difese_ospiti.csv"),
                   row.names = 1)
difese <- difese[rownames(esiti), ]
pannello <- cbind(esiti, difese)
names(pannello) <- c("PA", "PB", "PC", "CRISPR-Cas", "R-M")
dati <- stack(pannello)
dati$Isolato <- rep(rownames(pannello), times = ncol(pannello))
dati$Fonte <- ifelse(dati$ind %in% names(esiti), "1. Placche", "2. Annotazioni")

grafico_referti <- ggplot(dati, aes(x = ind, y = Isolato)) +
  geom_tile(aes(fill = factor(values)), color = "white", linewidth = 1) +
  geom_text(aes(label = values), size = 5) +
  facet_grid(~Fonte, scales = "free_x", space = "free_x") +
  scale_fill_manual(values = c("0" = "#EDF2F7", "1" = "#63C6BB"), guide = "none") +
  scale_y_discrete(limits = rev(rownames(pannello))) +
  labs(x = NULL, y = "Isolato") +
  theme_minimal(base_size = 14)
print(grafico_referti)
# Completa la scheda del caso e confronta B02 con B04.

# 5. CHIUSURA DEL FASCICOLO
esiti["B03", ]
genomi
# Quale candidato approfondisci per B03 usando entrambi i file?
esiti["B04", ]
# Per B04 puoi scegliere un solo candidato con questi dati?
# Salva questo script con Ctrl+S e completa la scheda_caso.md.
# Il nuovo isolato B05 non ha ancora un esito nel pannello.
