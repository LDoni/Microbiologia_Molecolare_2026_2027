composizione <- function(percentuali) {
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
  disegna_composizione()
  png(file.path(lab04_output, "composizione_funzionale.png"),
      width = 10, height = 6, units = "in", res = 150)
  disegna_composizione()
  dev.off()
}

confronta_referti <- function(dati, pannello) {
  colori <- c("Piastre 0" = "#E5F4F1", "Piastre 1" = "#63C6BB",
              "Referto 0" = "#FFF2DB", "Referto 1" = "#F5AE52")

  ggplot(dati, aes(x = ind, y = Isolato)) +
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
}
