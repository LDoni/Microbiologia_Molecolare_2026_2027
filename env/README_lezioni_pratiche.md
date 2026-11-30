# Preparare i PC per le lezioni pratiche

Su ogni PC conserva una copia del repository scrivibile dallo studente. Installa RStudio con il sistema operativo. Crea l’ambiente Conda una volta prima della lezione.

```bash
conda env create -f env/practical-classes.yml
conda activate micromol-aula
```

Avvia RStudio da questo ambiente e verifica nella **Console** che `library(phyloseq)` e `library(vegan)` funzionino. Apri sempre RStudio con la cartella del repository come cartella di lavoro.

## Dati locali

- **LAB 01.** Metti i FASTQ del test AmpWrap in `raw_fastqc/` e l’intera cartella di output dello stesso test in `short_test_output/`. Al suo interno deve esserci il `final_report.txt`. Conserva la struttura delle sottocartelle con tabella ASV e tassonomia. Per usare altri percorsi, imposta `MICROMOL_LAB01_READS` e `MICROMOL_AMPWRAP_OUTPUT` prima dell’attivazione. Usa percorsi assoluti per entrambi.
- **LAB 03.** Copia il pacchetto di dati d’aula in `ecoli_outbreak/`, mantenendo le sottocartelle e il manifest originale. I due FASTQ sintetici del caso E03 servono per FastQC. Il replay legge gli output preparati di assembly e QUAST dal pacchetto locale. Nessuno di questi file viene distribuito dal sito pubblico.
- **LAB 02 e LAB 04.** Il repository contiene l’oggetto R e i CSV utilizzati nelle lezioni pratiche.

Dalla cartella del repository, esegui il controllo e prepara le cartelle dei report prima dell’arrivo degli studenti.

```bash
bash tools/classroom-replay/prepare.sh
source tools/classroom-replay/activate.sh
```

Apri il terminale degli studenti nella cartella del repository, con l’ambiente e il replay già attivi. Puoi preconfigurare nel profilo della postazione la riga `source /percorso/al/repository/tools/classroom-replay/activate.sh` dopo l’attivazione Conda. Gli script nel PATH sono `ampwrap`, `spades.py` e `quast.py`. FastQC e MultiQC provengono dall’ambiente e producono report reali. Il replay è immediato e lavora con i dati locali.

Per ripetere la dimostrazione LAB 03, rinomina le cartelle `results/lab03/spades` e `results/lab03/quast` prima della lezione. Il replay protegge i risultati esistenti e richiede un percorso di output nuovo.
