# Installazione delle postazioni

Usa un clone locale scrivibile dall’account dello studente. Installa RStudio Desktop sul sistema Linux e crea l’ambiente Conda prima della lezione. Esegui i comandi dalla radice del clone.

```bash
conda env create -f env/practical-classes.yml
conda activate micromol-aula
bash scripts/init-classroom.sh
source tools/classroom-replay/activate.sh
```

Per ogni nuovo terminale, attiva l’ambiente e carica lo script `activate.sh` dalla radice del clone. Lo script aggiunge al `PATH` i replay `ampwrap`, `spades.py` e `quast.py`. FastQC e MultiQC arrivano da Conda. Avvia RStudio dallo stesso ambiente e controlla che la Console usi il suo R e che `getwd()` indichi la radice del clone.

`init-classroom.sh` controlla programmi, pacchetti R, file e checksum e prepara le cartelle scrivibili sotto `results/`. L’opzione `--headless` permette di verificare tutto da terminale su una macchina senza RStudio Desktop. Per ripetere SPAdes o QUAST, usa un nuovo percorso di output.

I dati sono già nel clone. LAB 01 usa `raw_fastqc/` e `short_test_output/results/`. LAB 02 usa `materials/Sea4Blue/` e `data-curation/lab02/`. LAB 03 usa `downloads/lab03/` e i piccoli file sintetici sotto `tools/classroom-replay/fixtures/lab03/`. LAB 04 usa `data-curation/lab04/` e la lettura locale in `materials/lab04/`. Durante le lezioni si apre il sito per le istruzioni e si lavora sui file locali.

Il controllo riguarda i file della versione corrente. La cronologia completa contiene ancora note didattiche archiviate in una versione precedente. Vedi il [rapporto di installazione](../docs/classroom-installation-report.md) prima di distribuire cloni con tutta la cronologia.
