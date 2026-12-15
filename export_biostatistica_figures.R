# Eseguire dalla radice. Ogni grafico è l'ultima espressione del blocco
# corrispondente in LAB02: nessuna seconda implementazione dei filtri.
fig_dir <- file.path("figures", "biostatistica")
dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)
sizes <- list("02-transect" = c(9, 5), "01-depth" = c(8, 5),
              "03-rarefaction" = c(9, 5), "08-composition-all" = c(10, 7),
              "08-composition-top" = c(12, 7), "05-alpha-richness" = c(9, 5.5),
              "06-pcoa-bray" = c(9, 6), "09-rda" = c(9, 6))
lines <- readLines("_sea4blue.qmd", warn = FALSE)
starts <- grep("^```r$", lines)
ends <- grep("^```$", lines)
lesson <- new.env(parent = globalenv())
saved <- character()
for (i in starts) {
  j <- min(ends[ends > i])
  result <- eval(parse(text = lines[(i + 1):(j - 1)]), envir = lesson)
  if (!inherits(result, "ggplot")) next
  caption <- lines[min(which(seq_along(lines) > j & grepl("figures/biostatistica/", lines)))]
  key <- sub(".*figures/biostatistica/([^)]*)[.]png.*", "\\1", caption)
  stopifnot(key %in% names(sizes), !key %in% saved)
  ggsave(file.path(fig_dir, paste0(key, ".png")), plot = result,
         width = sizes[[key]][1], height = sizes[[key]][2], dpi = 180, bg = "white")
  saved <- c(saved, key)
  message("OK ", key)
  if (length(saved) == length(sizes)) break
}
stopifnot(setequal(saved, names(sizes)))
