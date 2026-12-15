# Preparazione delle postazioni per le quattro lezioni

Questa preparazione si svolge **prima** delle lezioni. Ogni studente deve avere una copia locale scrivibile del progetto. I tempi delle lezioni non includono installazioni o download.

## 1. Ambiente e software di sistema

Usa un PC Linux con Conda/Miniforge e RStudio Desktop. Dalla radice del progetto:

~~~bash
conda env create -f env/practical-classes.yml
conda activate micromol-aula
bash scripts/init-classroom.sh
source tools/classroom-replay/activate.sh
~~~

Se l'ambiente esiste già, verifica prima con <code>conda env list</code> e attivalo; non creare copie parallele. Il nome previsto è <code>micromol-aula</code>.

Lo script di inizializzazione verifica programmi, pacchetti R, checksum dei dati e scrivibilità di <code>results/</code>. L'opzione <code>--headless</code> salta soltanto il requisito grafico RStudio: non dimostra che RStudio funzioni.

I launcher in <code>student-bin/</code> sono file eseguibili ordinari, quindi funzionano anche quando il progetto arriva da uno ZIP che non ripristina collegamenti simbolici. Se il programma usato per estrarre l'archivio non conserva i permessi, esegui:

~~~bash
chmod +x tools/classroom-replay/student-bin/ampwrap tools/classroom-replay/student-bin/spades.py tools/classroom-replay/student-bin/quast.py tools/classroom-replay/student-bin/mlst tools/classroom-replay/student-bin/snp-finder tools/classroom-replay/student-bin/phylo-finder tools/classroom-replay/student-bin/phage-annotate tools/classroom-replay/student-bin/defense-scan
~~~

## 2. Collegare RStudio all'ambiente corretto

Dopo aver attivato Conda:

~~~bash
RSTUDIO_WHICH_R="$CONDA_PREFIX/bin/R" rstudio Microbiologia_Molecolare.Rproj
~~~

Nella Console di RStudio controlla:

~~~r
R.home()
.libPaths()
getwd()
file.exists("Microbiologia_Molecolare.Rproj")
library(phyloseq)
library(vegan)
~~~

<code>R.home()</code> e le librerie devono essere compatibili con l'ambiente preparato. La cartella di lavoro deve essere la radice del corso e il controllo del file deve restituire <code>TRUE</code>. Apri uno script, esegui una selezione con Ctrl+Invio, mostra un grafico e salva un file in <code>results/lab02/</code> usando l'account dello studente.

Per l'avvio degli studenti è incluso <code>bash scripts/start-rstudio.sh</code>: imposta esplicitamente lo stesso R e apre il progetto. Chiudi eventuali sessioni RStudio avviate con un altro R prima del collaudo; il semplice doppio clic sul file di progetto può usare la configurazione di sistema.

Non usare per il nuovo percorso il progetto annidato in <code>materials/Sea4Blue/</code>: tutti gli script nuovi hanno percorsi relativi alla radice.

## 3. Verifiche delle attività

Esegui questi controlli nello stesso ambiente che useranno gli studenti:

~~~bash
python scripts/check_classroom_revision.py
python scripts/test_lab04_annotation.py
Rscript scripts/lab02/verifica_lab02.R
Rscript materials/lab04/verifica_lab04.R
~~~

Il primo controlla materiali, dati, accoppiamento delle reads dell'esempio e interfacce d'aula, con output temporanei e attese disabilitate. I successivi verificano gli script R e i valori attesi sui dati.

Esegui FastQC/MultiQC una volta su entrambi i dataset d'aula e apri i relativi HTML: il LAB01 contiene quattro FASTQ e richiede un controllo dei tempi sulla macchina più lenta; il LAB03 usa un esempio molto piccolo.

Nel terminale verifica quale programma sarà richiamato:

~~~bash
command -v fastqc
command -v multiqc
command -v ampwrap
command -v spades.py
command -v quast.py
command -v mlst
command -v snp-finder
command -v phylo-finder
command -v phage-annotate
command -v defense-scan
~~~

FastQC e MultiQC devono provenire dall'ambiente Conda. AmpWrap, SPAdes, QUAST, MLST, <code>snp-finder</code>, <code>phylo-finder</code>, <code>phage-annotate</code> e <code>defense-scan</code> devono provenire da <code>tools/classroom-replay/student-bin/</code>.

## 4. Comportamento delle interfacce

- <code>ampwrap short -i raw_fastqc -o results/lab01/ampwrap</code> verifica i quattro input e copia i risultati predisposti sotto <code>results/lab01/ampwrap/results/</code>.
- <code>spades.py</code> accetta la coppia del workflow LAB03; scrive i tre contig dell'esempio.
- <code>quast.py</code> accetta quei contig oppure i dieci assembly del caso; restituisce i rispettivi report.
- <code>mlst</code>, <code>snp-finder</code> e <code>phylo-finder</code> preparano, nell'ordine, tipizzazione, matrice core-SNP e alberi del pannello LAB03.
- Per il pannello LAB03, questi comandi controllano gli input e consegnano report già verificati; non eseguono le analisi genomiche complete. Dillo alla classe come parte dell'inquadramento della simulazione.
- <code>phage-annotate</code> accetta i FASTA del pannello PA/PB/PC e consegna annotazioni funzionali e referto dei fagi.
- <code>defense-scan</code> accetta i FASTA B01-B04 e consegna annotazioni, sistemi di difesa e tabella per R.
- I comandi d'aula mostrano l'avanzamento delle fasi e la durata standard è 210 secondi; per i collaudi imposta <code>CLASSROOM_REPLAY_DURATION=0</code>.
- Le cartelle di output già esistenti vengono protette. Per una ripetizione usa un nuovo nome e aggiorna il percorso del passaggio successivo.

Non lasciare già create le cartelle di output dei programmi nella copia distribuita agli studenti, incluse <code>results/lab04/annotazione_fagi</code> e <code>results/lab04/annotazione_batteri</code>. Per il collaudo usa cartelle temporanee o nomi dedicati. I due programmi LAB04 richiedono soltanto Python standard, già incluso in <code>micromol-aula</code>: non serve modificare l'ambiente Conda. Per i dettagli vedi <code>docs/lab04-annotation-tools.md</code>.

## 5. Sito e browser

Ricostruisci tutte le pagine:

~~~bash
quarto render
quarto preview
~~~

Controlla nella versione appena generata:

- che i quattro laboratori siano interamente leggibili in italiano;
- che immagini, pulsanti per ingrandire, blocchi copiabili e soluzioni funzionino;
- che i quiz mostrino feedback e lo cancellino quando si cambia scelta;
- che una finestra stretta non renda il testo inaccessibile;
- che non compaiano nickname, punteggi o export delle risposte.

Lo script <code>scripts/test-lab-browser.cjs</code> automatizza questi controlli se sono installati Playwright e il suo browser. Imposta <code>COURSE_TEST_URL</code> all'indirizzo dell'anteprima; opzionalmente <code>CHROMIUM_EXECUTABLE_PATH</code> a un Chromium reale.

## 6. Distribuire i file

La copia di ogni studente contiene già FASTQ, tabelle, script e figure. Il sito può essere aperto via Pages o da un server locale; i comandi leggono comunque la copia sul PC.

Nel repository storico rimangono note didattiche di versioni precedenti. Per distribuire soltanto il materiale corrente usa un archivio della versione scelta o una copia di lavoro senza la cronologia. Non è necessario riscrivere la storia Git per svolgere le lezioni.

Per l'anteprima editoriale generata con Pandoc, vedi <code>docs/revisione_italiano_2026_12_03_v2.md</code>: non sostituisce il controllo Quarto e RStudio sulla postazione.
