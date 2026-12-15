# Verifica tecnica del fascicolo e del passaggio terminale -> R.
# Avviare dalla radice: Rscript materials/lab04/verifica_lab04.R
# Esegue i due comandi d'aula con attese disabilitate, in una cartella temporanea.
# Non modifica i risultati degli studenti e non esegue analisi genomiche reali.

verifica_lab04 <- function() {
  radice <- normalizePath(".", mustWork = TRUE)
  base <- file.path(radice, "materials/lab04/caso")
  traccia <- file.path(radice, "materials/lab04/lab04_guidato.R")
  stopifnot(file.exists(traccia))
  python <- unname(Sys.which("python3"))
  if (!nzchar(python)) python <- unname(Sys.which("python"))
  if (!nzchar(python)) stop("Python non trovato: attiva l'ambiente micromol-aula.")

  temporanea <- tempfile("lab04 verifica ")
  dir.create(temporanea)
  on.exit(unlink(temporanea, recursive = TRUE), add = TRUE)
  output_fagi <- file.path(temporanea, "annotazione_fagi")
  output_batteri <- file.path(temporanea, "annotazione_batteri")

  esegui <- function(nome, ingresso, uscita) {
    comando <- file.path(radice, "tools/classroom-replay/student-bin", nome)
    stopifnot(file.exists(comando))
    risultato <- suppressWarnings(system2(
      python,
      args = c(shQuote(comando), "-i", shQuote(ingresso), "-o", shQuote(uscita)),
      env = "CLASSROOM_REPLAY_DURATION=0", stdout = TRUE, stderr = TRUE
    ))
    stato <- attr(risultato, "status")
    if (!is.null(stato) && stato != 0L) {
      stop(nome, " non completato:\n", paste(risultato, collapse = "\n"))
    }
  }

  esegui("phage-annotate", file.path(radice, "materials/lab04/genomes/phages"), output_fagi)
  esegui("defense-scan", file.path(radice, "materials/lab04/genomes/bacteria"), output_batteri)

  placche <- read.csv(file.path(base, "placche_B01.csv"))
  genomi <- read.csv(file.path(output_fagi, "referto_genomi.csv"))
  esiti <- read.csv(file.path(base, "risposte_ospiti.csv"), row.names = 1)
  difese <- read.csv(file.path(output_batteri, "difese_ospiti.csv"), row.names = 1)
  registro <- read.csv(file.path(base, "registro.csv"))
  genomi_attesi <- read.csv(file.path(base, "referto_genomi.csv"))
  difese_attese <- read.csv(file.path(base, "difese_ospiti.csv"), row.names = 1)

  stopifnot(identical(genomi, genomi_attesi), identical(difese, difese_attese))
  stopifnot(identical(placche$fago, c("PA", "PB", "PC")))
  stopifnot(identical(placche$placche_B01, c(12L, 9L, 0L)))
  stopifnot(identical(dim(esiti), c(4L, 3L)))
  stopifnot(identical(rownames(esiti), rownames(difese)))
  stopifnot(identical(colnames(esiti), placche$fago))
  stopifnot(all(as.matrix(esiti) %in% c(0L, 1L)))
  stopifnot(all(as.matrix(difese) %in% c(0L, 1L)))
  stopifnot(all(as.integer(unlist(esiti["B01", ], use.names = FALSE)) == as.integer(placche$placche_B01 > 0)))
  stopifnot(identical(esiti$PB, c(1L, 0L, 0L, 1L)))
  stopifnot(sum(esiti$PB) == 2)
  stopifnot(difese["B02", "CRISPR_Cas"] == 1, difese["B04", "CRISPR_Cas"] == 1)
  stopifnot(esiti["B02", "PB"] != esiti["B04", "PB"])
  stopifnot(!"B05" %in% rownames(esiti))
  stopifnot(registro$stato_test[registro$isolato == "B05"] == "in attesa")

  ordine <- match(placche$fago, genomi$fago)
  candidati <- placche$fago[placche$placche_B01 > 0 &
                            genomi$modulo_lisogenia[ordine] == "non_rilevato"]
  stopifnot(identical(candidati, "PB"))

  # Il referto mancante deve fermare la traccia: nessun ripiego sui file sorgente.
  ambiente_mancante <- new.env(parent = globalenv())
  ambiente_mancante$lab04_output <- temporanea
  ambiente_mancante$lab04_output_phages <- file.path(temporanea, "non_prodotto")
  ambiente_mancante$lab04_output_bacteria <- output_batteri
  errore <- tryCatch(source(traccia, local = ambiente_mancante, echo = FALSE),
                     error = function(e) e)
  stopifnot(inherits(errore, "error"))
  stopifnot(grepl("phage-annotate", conditionMessage(errore), fixed = TRUE))

  # Questi percorsi sostituiscono i default della traccia solo nel test.
  # La traccia legge realmente gli output prodotti dai due launcher.
  ambiente <- new.env(parent = globalenv())
  ambiente$lab04_output <- temporanea
  ambiente$lab04_output_phages <- output_fagi
  ambiente$lab04_output_bacteria <- output_batteri
  grafico <- file.path(temporanea, "grafico.pdf")
  pdf(grafico)
  dispositivo <- dev.cur()
  tryCatch(source(traccia, local = ambiente, echo = FALSE),
           finally = dev.off(dispositivo))
  stopifnot(file.info(grafico)$size > 0)
  immagini <- file.path(temporanea, c("composizione_funzionale.png", "mappa_esiti.png", "grafico_referti.png"))
  stopifnot(all(file.exists(immagini)), all(file.size(immagini) > 0))
  esportati <- read.csv(file.path(temporanea, "candidati.csv"))
  stopifnot(identical(dim(ambiente$screening), c(3000L, 3L)),
            !anyDuplicated(ambiente$screening$phage_id),
            identical(as.integer(table(ambiente$screening$screening_result)), c(2997L, 3L)),
            identical(names(esportati), c("phage_id", "collection", "screening_result")),
            identical(esportati$phage_id, c("PH0572", "PH1843", "PH2761")),
            identical(esportati$collection, c("Marine", "Sediment", "Freshwater")),
            all(esportati$screening_result == "Positive"))
  stopifnot(identical(ambiente$genomi, genomi_attesi))
  stopifnot(identical(dim(ambiente$funzioni), c(7L, 3L)),
            identical(names(ambiente$funzioni), c("Fago X", "Fago Y", "Fago Z")),
            all(colSums(ambiente$funzioni) == c(90, 90, 70)),
            all(abs(colSums(ambiente$percentuali) - 100) < 1e-8),
            all(round(ambiente$percentuali["Funzione sconosciuta", ], 1) == c(33.3, 37.8, 34.3)))
  stopifnot(identical(ambiente$difese, difese_attese))
  cat("OK: comandi d'aula, output, importazioni R, candidati, esiti, difese e grafico.\n")
  cat("Il controllo non sostituisce una prova dell'interfaccia RStudio.\n")
}

verifica_lab04()
