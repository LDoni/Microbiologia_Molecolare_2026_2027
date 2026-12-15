# Eseguire dopo la traccia o con Rscript dalla radice dopo i comandi d’aula.
source("materials/lab03/analisi_guidata.R")
stopifnot(identical(dim(vf), c(10L, 14L)),
          identical(names(vf)[1:4], c("gene", "description", "frequency_n", "frequency_pct")),
          setequal(names(vf)[5:14], campioni$sample_id))
stopifnot(all(vf_matrix %in% 0:1),
          all(colSums(vf_matrix) == vf$frequency_n),
          all(100 * colMeans(vf_matrix) == vf$frequency_pct))
stopifnot(nrow(campioni) == 10L, identical(dim(distanze_snp), c(10L, 10L)),
          all(file.size(file.path("results/lab03/plots",
            c("ritenzione.png", "profili.png", "quast_n50.png", "vf_heatmap.png", "vf_frequency.png",
              "distanze_snp.svg", "distanze_snp.png", "distanze_p01.png",
              "distanze_pazienti.png", "alberi_confronto.svg", "alberi_confronto.png"))) > 0))

for (tabella in list(trim, assembly, quadro, tassonomia, mlst, profili)) {
  stopifnot(nrow(tabella) == 10L, setequal(tabella$sample_id, campioni$sample_id))
}
stopifnot(all(file.exists(file.path("results/lab03/assembly", assembly$file))),
          all(trim$reads_in == trim$reads_removed + trim$reads_out),
          all(trim$bp_in == trim$bp_removed + trim$bp_out),
          sum(profili$tipo == "Non assegnato") == 1L)
