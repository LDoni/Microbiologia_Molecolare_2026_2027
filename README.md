# Microbiologia Molecolare 2026/2027

Materiale delle quattro lezioni pratiche: **150 minuti per LAB01 e circa 125–130 minuti per ciascuna delle lezioni 2–4**. La versione italiana parte da zero con Linux e R e usa gli stessi strumenti nelle applicazioni.

[Sito del corso](https://ldoni.github.io/Microbiologia_Molecolare_2026_2027/) · [Preparare i PC](env/README_lezioni_pratiche.md)

## Percorso per gli studenti

| Lezione | Contenuto | Pagina |
|---|---|---|
| 1 | Linux, FASTQ, FastQC/MultiQC, AmpWrap e tabelle ASV | [LAB01](lab-01-fastq-asv.qmd) |
| 2 | RStudio da zero e analisi di SEA4BLUE | [LAB02](lab-02-atlantic-microbiome.qmd) |
| 3 | Workflow reads/assembly, metriche, SNP e interpretazione di un caso | [LAB03](lab-03-interactive-investigation.qmd) |
| 4 | Un caso integrato: placche, annotazione da terminale, altri ospiti e sistemi di difesa | [LAB04](lab-04-virtual-experiment.qmd) |

Tutti i file servono dalla **cartella principale del corso**. Gli script e gli appunti dello studente si salvano sotto <code>results/</code>. Non sono richiesti download durante le lezioni. Il sito offre feedback e soluzioni; non raccoglie nomi o punteggi.

## Preparare la postazione

Sul PC Linux devono essere già disponibili Conda/Miniforge e RStudio Desktop. Prima dell'arrivo degli studenti:

~~~bash
conda env create -f env/practical-classes.yml
conda activate micromol-aula
bash scripts/init-classroom.sh
source tools/classroom-replay/activate.sh
~~~

Per aprire RStudio con l'R dell'ambiente:

~~~bash
RSTUDIO_WHICH_R="$CONDA_PREFIX/bin/R" rstudio Microbiologia_Molecolare.Rproj
~~~

L'avvio esplicito sopra è una verifica del docente. Le lezioni usano <code>bash scripts/start-rstudio.sh</code>, che seleziona lo stesso R e lo stesso progetto. Non installare il vecchio ambiente completo per eseguire le attività d'aula.

## Programmi e dati

- **FastQC, MultiQC e R** elaborano i file locali.
- **AmpWrap, SPAdes e QUAST nell'interfaccia d'aula** usano risultati predisposti e controlli sugli input. Le funzionalità accettate sono indicate nel rispettivo help; l'interfaccia non sostituisce i programmi completi.
- La durata standard dell'avanzamento è 210 secondi con activate.sh. Per i test automatici si può impostare <code>CLASSROOM_REPLAY_DURATION=0</code>.
- I dati del QC LAB01 e il report AmpWrap disponibile hanno conteggi iniziali diversi. La lezione usa il denominatore del rispettivo report e non attribuisce una causa non documentata a questa differenza.
- Il piccolo workflow LAB03 è separato dai dieci isolati del fascicolo. Le metriche del suo report descrivono gli stessi contig forniti al comando.
- LAB04 usa un fascicolo costruito con PA/PB/PC e B01-B05. Schemi, tabelle e referti sono documentati in <code>materials/lab04/caso/PROVENIENZA.md</code>; non sono analisi su nuovi genomi.
- I comandi <code>phage-annotate</code> e <code>defense-scan</code> del LAB04 ricevono FASTA del corso, mostrano l'avanzamento e scrivono referti prestabiliti nell'output scelto. Sono disponibili dopo la stessa attivazione degli altri comandi d'aula. Documentazione: [docs/lab04-annotation-tools.md](docs/lab04-annotation-tools.md).

La provenienza e la natura degli esempi sono documentate nelle sezioni Metodi e nei manifest locali.

## File principali

| Percorso | Uso |
|---|---|
| <code>Microbiologia_Molecolare.Rproj</code> | Progetto RStudio comune alle lezioni |
| <code>materials/lab01/</code> | Scheda di lavoro e schemi |
| <code>materials/lab02/</code> | Script guidato, funzioni di supporto, verifica R |
| <code>materials/Sea4Blue/</code> | Oggetto phyloseq e materiale sorgente |
| <code>materials/lab03/</code> | Registro italiano, script, scheda ed esempio compatto |
| <code>materials/lab04/</code> | Fascicolo integrato, script R, scheda, figure e provenienza |
| <code>raw_fastqc/</code> | Quattro FASTQ del LAB01 |
| <code>short_test_output/results/</code> | Output AmpWrap predisposti |
| <code>data-curation/</code> e <code>downloads/lab03/</code> | Tabelle scientifiche conservate |
| <code>figures/</code> | Figure locali usate dal sito |
| <code>tools/classroom-replay/</code> | Interfacce dei comandi d'aula |
| <code>env/</code> | Ambiente e controllo delle postazioni |
| <code>docs/</code> | Guide e rapporto di revisione |

## Anteprima e pubblicazione

La sorgente del sito è Quarto:

~~~bash
quarto preview
~~~

Per ricostruire il sito statico:

~~~bash
quarto render
~~~

La GitHub Action pubblica il risultato su <code>gh-pages</code>. Il contenuto precedente di <code>_site/</code> può essere vecchio: ricostruirlo dopo aver modificato le sorgenti. I dati d'aula non devono essere copiati nell'artefatto Pages.

Per una verifica del contenuto senza Quarto è disponibile <code>scripts/build_review_preview.py</code>, che produce un'anteprima HTML con Pandoc. È uno strumento di revisione, non il processo di pubblicazione.

La revisione corrente è descritta in [docs/revisione_italiano_2026_12_03_v2.md](docs/revisione_italiano_2026_12_03_v2.md).

## Provenienza del progetto

Adattato da [EBosi/phd-microbiome-2026](https://github.com/EBosi/phd-microbiome-2026). Gli output AmpWrap provengono dal materiale di [AmpWrap](https://github.com/LDoni/AmpWrap). I dati SEA4BLUE, i riferimenti del caso e PhageHostLearn conservano le proprie fonti.

Le vecchie istruzioni per installare la pipeline completa sono conservate in [docs/archivio-installazione-originale.md](docs/archivio-installazione-originale.md). La guida operativa corrente è quella delle postazioni d'aula.
