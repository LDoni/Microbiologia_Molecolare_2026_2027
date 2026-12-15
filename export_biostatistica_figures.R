# Dalla radice del progetto, dopo tutorial_completo.R.
# Nessun calcolo aggiuntivo. Copia soltanto i PNG citati nella pagina.
page <- paste(readLines("_sea4blue.qmd"), collapse = "\n")
images <- regmatches(page, gregexpr("figures/biostatistica/[[:alnum:]_]+[.]png", page))[[1]]
inputs <- file.path("results/lab02", basename(images))
stopifnot(length(images) == 11L, !anyDuplicated(images))
missing <- inputs[!file.exists(inputs)]
if (length(missing)) stop("Prima esegui tutorial_completo.R. Mancano: ", paste(missing, collapse = ", "))
dir.create("figures/biostatistica", recursive = TRUE, showWarnings = FALSE)
stopifnot(all(file.copy(inputs, images, overwrite = TRUE)),
          all(tools::md5sum(inputs) == tools::md5sum(images)))
message(length(images), " figure copiate senza modifiche.")
