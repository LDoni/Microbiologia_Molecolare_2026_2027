# Eseguire dopo la traccia o con Rscript dalla radice dopo i comandi d’aula.
pdf(NULL)
source("materials/lab03/analisi_guidata.R")
dev.off()
stopifnot(!any(grepl("\\b(if|ifelse|interactive|stopifnot|file[.]exists|exists)\\s*[(]",
                     readLines("materials/lab03/analisi_guidata.R"), perl = TRUE)))

stopifnot(identical(dim(vf), c(10L, 14L)),
          identical(names(vf)[1:4], c("gene", "description", "frequency_n", "frequency_pct")),
          setequal(names(vf)[5:14], campioni$sample_id))
stopifnot(all(vf_matrix %in% 0:1),
          all(colSums(vf_matrix) == vf$frequency_n),
          all(100 * colMeans(vf_matrix) == vf$frequency_pct))
stopifnot(nrow(campioni) == 10L, identical(dim(distanze_snp), c(10L, 10L)),
          all(file.size(file.path("results/lab03/plots",
            c("ritenzione.png", "profili.png", "quast_n50.png", "quast_contig.png", "profilo_circolare.png", "vf_heatmap.png", "vf_frequency.png",
              "distanze_snp.svg", "distanze_snp.png", "distanze_p01.png",
              "distanze_pazienti.png", "rete_core_snp.png", "alberi_confronto.svg", "alberi_confronto.png"))) > 0))

for (tabella in list(trim, qc, quadro, tassonomia, mlst, profili)) {
  stopifnot(nrow(tabella) == 10L, setequal(tabella$sample_id, campioni$sample_id))
}
assembly_files <- list.files("results/lab03/assembly", pattern = "[.]fasta[.]gz$", recursive = TRUE)
assembly_samples <- ifelse(basename(assembly_files) == "contigs.fasta.gz",
                          basename(dirname(assembly_files)),
                          sub("[.]fasta[.]gz$", "", basename(assembly_files)))
stopifnot(setequal(assembly_samples, qc$sample_id),
          all(file.exists(file.path("results/lab03/assembly", dirname(assembly_files), basename(assembly_files)))),
          all(trim$reads_in == trim$reads_removed + trim$reads_out),
          all(trim$bp_in == trim$bp_removed + trim$bp_out),
          sum(profili$tipo == "Non assegnato") == 1L)

riepilogo_genomi <- read.csv("results/lab03/profili_genomici.csv")
stopifnot(nrow(riepilogo_genomi) == 10L,
          !anyDuplicated(riepilogo_genomi$sample_id),
          all(riepilogo_genomi$GC_percent == qc$GC_percent[match(riepilogo_genomi$sample_id, qc$sample_id)]),
          all(as.matrix(riepilogo_genomi[geni]) == vf_matrix[riepilogo_genomi$sample_id, geni]),
          file.size("results/lab03/plots/profilo_circolare.svg") > 0)
