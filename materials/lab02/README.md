# Materiali della lezione 2

Aprire `Microbiologia_Molecolare.Rproj` nella radice del corso. La lezione italiana è in `lab-02-atlantic-microbiome.qmd`; `intro-r.qmd` è la scheda pratica e `biostatistica.qmd` la guida all'interpretazione.

Apri soltanto `materials/lab02/tutorial_completo.R`. Salva la copia di lavoro in `results/lab02/` ed esegui una sezione per volta. Le funzioni e i controlli tecnici sono raccolti in `scripts/lab02/`.

## Dati e verifiche

La ricchezza e la rarefazione usano 1.222 ASV ambientali prima del filtro sulle rare. Le percentuali e la normalizzazione CSS partono dalle 1.219 ASV filtrate. La PCoA usa le distanze Bray-Curtis su log-CSS. Le vecchie coordinate archiviate in data-curation si riferiscono a un’altra trasformazione.

## Anomalia del registro da verificare

Per sa9, `NavigationDay` è 4 ma `Date` è `26/06/2022`; per sa1 il giorno 1 è `23/05/2022`. Non è stata corretta una data per deduzione. La discrepanza diventa un breve esercizio di controllo dei metadati. I grafici delle stazioni seguono `NavigationDay`; la data originale resta nel dataset.

## Aggiornamento del sito

Il filtro `scripts/lab02/tutorial.lua` legge le sezioni delimitate da `# @lab02 nome` nello script. Modifica il codice R solo in `tutorial_completo.R`. Mantieni i delimitatori per collegare lo script ai blocchi della pagina.

Per aggiornare le figure, esegui dalla radice in una copia di lavoro pulita, senza risultati degli studenti.

```bash
Rscript --vanilla materials/lab02/tutorial_completo.R
Rscript --vanilla export_biostatistica_figures.R
Rscript --vanilla scripts/lab02/verifica_lab02.R
quarto render
```

Il render legge il codice e i PNG locali senza rieseguire l’analisi.
