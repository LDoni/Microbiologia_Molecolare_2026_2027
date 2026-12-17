# LAB04: Alla ricerca di un batteriofago

Lo screening sintetico di 3.000 fagi produce la richiesta locale `results/lab04/candidati.csv`. Il percorso prosegue con il fascicolo del laboratorio: osservazione delle placche su B01,
annotazione dei file dei fagi dal terminale, confronto di Fago B su quattro isolati
e annotazione dei file batterici per leggere i sistemi di difesa. PA, PB e PC sono i codici tecnici dei file di Fago A, Fago B e Fago C.

## File di lavoro

- `lab04_guidato.R`: traccia da aprire nel progetto principale e salvare come
  `results/lab04/lab04_appunti.R`. I sette blocchi usano R base e ggplot2.
- `scheda_caso.md`: brevi campi per raccogliere osservazioni e decisioni.
- `genomes/phages/`: file FASTA con codici tecnici PA, PB e PC per Fago A, Fago B e Fago C, da passare a `phage-annotate`.
- `genomes/bacteria/`: file FASTA di B01-B04, da passare a `defense-scan`.
- `phage_screening.csv`: dati sintetici con tre esiti positivi prestabiliti (PH0572, PH1843, PH2761).
- `caso/placche_B01.csv`: tabella collegata alla prima figura.
- `caso/risposte_ospiti.csv`: quattro isolati per tre fagi, con esiti 1/0.
- `caso/registro.csv`: elenco del fascicolo; B05 è in attesa di test.

`caso/referto_genomi.csv` e `caso/difese_ospiti.csv` sono i riferimenti del
fascicolo per la preparazione e le verifiche. La traccia degli studenti legge
le copie prodotte dai comandi sotto `results/lab04/`, non questi due file.

## Dal terminale ai file da aprire in R

Dalla cartella principale del corso, nell'ambiente già predisposto:

```bash
conda activate micromol-aula
source tools/classroom-replay/activate.sh
mkdir -p results/lab04
phage-annotate --help
phage-annotate -i materials/lab04/genomes/phages -o results/lab04/annotazione_fagi
defense-scan --help
defense-scan -i materials/lab04/genomes/bacteria -o results/lab04/annotazione_batteri
```

Nella lezione i due comandi si eseguono in momenti diversi. Prima si leggono
`annotation.tsv` e `report.txt` dei fagi, poi si importa
`results/lab04/annotazione_fagi/referto_genomi.csv` in R. Per i batteri si
aprono anche `defense_systems.tsv` e, in R,
`results/lab04/annotazione_batteri/difese_ospiti.csv`.

Ogni comando scrive nella nuova cartella indicata con `-o`. Per un secondo
avvio bisogna scegliere una cartella diversa e aggiornare anche il percorso
usato in R. La traccia `lab04_guidato.R` non avvia programmi Linux: se manca
un referto, si ferma con il comando da eseguire. Non recupera silenziosamente
un'altra copia della tabella.

I due comandi sono interfacce del corso: verificano i file di ingresso e
scrivono referti prestabiliti. I FASTA sono sequenze artificiali compatte;
non sono genomi biologici né la sorgente di un'annotazione calcolata.
DefenseFinder non viene eseguito. Le figure sono schemi originali e i valori
del fascicolo sono costruiti per l'esercizio. Il dettaglio e le fonti
concettuali sono in `caso/PROVENIENZA.md`.

## Figure e verifiche

`python materials/lab04/genera_caso_integrato.py` rigenera i quattro SVG
`figures/lab04/caso_*.svg` dagli stessi file del fascicolo. Non serve eseguirlo
durante la lezione. Richiede solo Python standard. I numeri dei simboli nel
secondo pannello rappresentano la presenza di placche, non un conteggio
quantitativo per confrontare la produttività sui quattro isolati.

`Rscript materials/lab04/verifica_lab04.R` genera entrambi gli output con i
comandi del corso in una cartella temporanea, con l'attesa disabilitata. Poi
esegue la traccia R su quelle tabelle e verifica importazioni, candidati,
esiti, difese e grafici. Controlla anche che un referto assente produca un
errore comprensibile. Non legge né modifica i risultati degli studenti.
Va eseguito nell'ambiente d'aula. Il test automatico non verifica l’interfaccia di RStudio.

## Materiale precedente

I dati PhageHostLearn in `data-curation/lab04/`, le loro figure e la lettura
`cady-2012-reading.md` restano disponibili come risorse originali. Non sono
stati modificati o rinominati per attribuire loro i risultati del nuovo caso.
Il vecchio `genera_figure_lab04.py` riproduce quelle figure, non il fascicolo.
