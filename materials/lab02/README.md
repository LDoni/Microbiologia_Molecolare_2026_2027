# Materiali della lezione 2

Aprire `Microbiologia_Molecolare.Rproj` nella radice del corso. La lezione italiana è in `lab-02-atlantic-microbiome.qmd`; `intro-r.qmd` è la scheda pratica e `biostatistica.qmd` la guida all'interpretazione.

- `lezione02.R`: traccia per studenti, da aprire in RStudio e salvare come copia in `results/lab02/`. Eseguire una sezione per volta.
- `funzioni_sea4blue.R`: definisce i filtri documentati, la conversione in matrice di abbondanze relative e il grafico PCoA. Non contiene nuovi risultati simulati.
- `verifica_lab02.R`: controllo numerico contro le tabelle di riferimento, da eseguire con `Rscript materials/lab02/verifica_lab02.R` dalla radice del corso.
- `genera_figure.py`: rigenera i quattro grafici italiani dai CSV già presenti in `data-curation/lab02/`. Eseguire dalla radice con Python, pandas, numpy e matplotlib. Non ricalcola filtri o test e non modifica i dati.

## Dati e verifiche

I valori descritti nella lezione sono stati confrontati con le tabelle archiviate: 17 campioni e 1.312 ASV iniziali, 15 campioni e 1.219 ASV dopo i filtri; PERMANOVA R² 0,487205308355249 e p 0,001; dispersione per permutazione p 0,09. Questi sono i risultati di riferimento dei file, non un nuovo run R eseguito nella revisione editoriale.

I conteggi del controllo negativo e positivo sono 43 e 43.179. sa4 e sa6 hanno rispettivamente 205 e 271 ASV, Shannon 3,70015690482814 e 3,69393995038382; le proporzioni di Alteromonas sono lette da `genus_composition_top12.csv`.

L'ordine dei campioni è allineato esplicitamente tra matrice e metadati prima dei test. La PCoA usa `cmdscale(..., add = TRUE)`, come l'analisi di riferimento, e il disegno mantiene la stessa scala sui due assi. La funzione dei filtri replica l'ordine di `scripts/lab02/analyze_lab02.R`.

## Anomalia del registro da verificare

Per sa9, `NavigationDay` è 4 ma `Date` è `26/06/2022`; per sa1 il giorno 1 è `23/05/2022`. Non è stata corretta una data per deduzione. La discrepanza diventa un breve esercizio di controllo dei metadati. I grafici delle stazioni seguono `NavigationDay`; la data originale resta nel dataset.

## Figure

- `figures/lab02/rstudio_schema_it.svg`: schema originale, orientativo, dei pannelli RStudio; non è uno screenshot.
- `figures/lab02/lab02_profondita_it.svg`: conteggi della tabella iniziale.
- `figures/lab02/lab02_diversita_it.svg`: ricchezza e Shannon dai CSV.
- `figures/lab02/lab02_composizione_it.svg`: composizione dei generi; le righe per campione sommano a uno prima della conversione in percentuali, verificata dallo script.
- `figures/lab02/lab02_pcoa_it.svg`: coordinate archiviate, senza ricalcolare l'ordinamento.

Le corrispondenti PNG sono disponibili per l'ispezione e le diapositive. Transetto e gel sono riusati dal materiale SEA4BLUE già incluso nel corso, con attribuzione nella pagina. Il gel non viene interpretato come identificazione tassonomica, quantificazione assoluta o prova della natura del segnale nel controllo N.

## Verifica su una postazione d'aula

Nell'ambiente `micromol-aula`, eseguire la traccia a sezioni da una sessione R pulita e verificare conteggi, grafici e tre statistiche contro il CSV di riferimento. Controllare anche RStudio Desktop e la cartella di lavoro impostata dal progetto. Le analisi sono reali su un dataset piccolo; non è richiesto un download in aula.
