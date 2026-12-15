# LAB04: annotazione dei fagi e sistemi di difesa

Aggiornamento del 4 dicembre 2026. Due comandi del corso collegano il terminale Linux ai referti del caso PA/PB/PC e B01-B04. L'interfaccia è volutamente breve: gli studenti indicano i FASTA, scelgono una cartella di output e aprono i file prodotti.

## Uso nella lezione

Dalla radice del progetto, con l'ambiente `micromol-aula` attivo:

```bash
source tools/classroom-replay/activate.sh
mkdir -p results/lab04

phage-annotate --help
phage-annotate -i materials/lab04/genomes/phages -o results/lab04/annotazione_fagi

defense-scan --help
defense-scan -i materials/lab04/genomes/bacteria -o results/lab04/annotazione_batteri
```

Entrambi accettano `-i`/`--input` e `-o`/`--outdir`/`--output`. L'input può essere una cartella del pannello o un solo FASTA. La cartella superiore dell'output deve esistere; la cartella di destinazione deve essere nuova. Un secondo tentativo richiede un nome diverso, per conservare i risultati precedenti.

```bash
defense-scan -i materials/lab04/genomes/bacteria/B02.fasta -o results/lab04/solo_B02
cat results/lab04/solo_B02/defense_systems.tsv
```

Il lancio ordinario mostra quattro fasi e dura circa 210 secondi con activate.sh. `--help` e `--version` rispondono subito. La variabile `CLASSROOM_REPLAY_DURATION` permette di cambiare l'attesa; i test usano il valore `0`. Non sono necessarie installazioni aggiuntive, database o connessioni di rete.

## File prodotti

| Comando | File | Contenuto |
|---|---|---|
| `phage-annotate` | `annotation.tsv` | Moduli funzionali dei soli fagi passati al comando |
| `phage-annotate` | `referto_genomi.csv` | Riepilogo da importare in R nella missione 2 |
| `phage-annotate` | `report.txt` | Breve referto leggibile con `cat` |
| `defense-scan` | `annotation.tsv` | Funzioni generali e sistemi del pannello batterico |
| `defense-scan` | `defense_systems.tsv` | Sistemi rilevati, una riga per sistema e isolato |
| `defense-scan` | `difese_ospiti.csv` | Tabella 0/1 da importare in R nella missione 4 |
| `defense-scan` | `report.txt` | Breve referto per gli isolati analizzati |
| Entrambi | `run.log` | Fasi del comando |
| Entrambi | `provenance.json` | Identificativi, versione, natura dei risultati e checksum |

Per B01 il file `defense_systems.tsv` contiene soltanto l'intestazione: nel pannello non è riportato alcuno dei due sistemi considerati. La tabella riepilogativa mantiene la riga B01 con due zeri. Il file vuoto di risultati non viene trasformato in una riga di rilevamento.

Le due importazioni della traccia R usano gli output appena prodotti:

```r
genomi <- read.csv("results/lab04/annotazione_fagi/referto_genomi.csv")
difese <- read.csv("results/lab04/annotazione_batteri/difese_ospiti.csv", row.names = 1)
```

Se i file mancano, lo script indica quale comando eseguire. Le osservazioni sulle placche e sugli altri ospiti restano nel fascicolo iniziale: sono un tipo di risultato diverso dall'annotazione.

## Dati e funzionamento

Gli input sono sette FASTA artificiali di formato: tre da 12.000 basi per PA/PB/PC e quattro da 24.000 basi per B01-B04. Non rappresentano genomi biologici né sostengono le annotazioni riportate. Il generatore riproducibile è `scripts/lab04/prepare_annotation_examples.py`; la provenienza completa è in `materials/lab04/caso/PROVENIENZA.md`.

I programmi associano i FASTA ai referti tramite SHA-256. Un file copiato o rinominato è riconosciuto se i byte sono identici; una sequenza modificata, un campione ignoto o il tipo di input sbagliato vengono rifiutati. Le cartelle possono contenere sottoinsiemi del pannello. Sono rifiutati duplicati, contenuti estranei e cartelle miste fagi/batteri.

Il manifest `tools/classroom-replay/fixtures/lab04/manifest.json` collega input e referti, con i checksum delle tabelle sorgenti. I referti sono verificati prima di scrivere. Per un singolo campione i file sono copiati senza modifiche; per più campioni sono aggregati mantenendo una sola intestazione e l'ordine del manifest. Non vengono aggiunte righe per campioni assenti.

Gli output riproducono il caso già presente: PA include integrazione/regolazione della lisogenia; PB e PC riportano struttura, replicazione e lisi; B02 e B04 riportano CRISPR-Cas; B03 restrizione-modificazione. B02 e B04 restano il confronto che separa presenza di un sistema ed esito osservato con PB. Non sono state introdotte nuove analisi o nuove conclusioni biologiche.

Le cartelle di output già esistenti e i percorsi nei materiali sono protetti. La pubblicazione dei file avviene soltanto dopo la preparazione completa, con operazione atomica su Linux; un errore non lascia referti parziali. I nomi `phage-annotate` e `defense-scan` identificano interfacce del corso e non installazioni di programmi di ricerca. L'help e i metadati documentano che i referti sono prestabiliti.

## Verifica prima della distribuzione

```bash
python3 scripts/test_lab04_annotation.py
python3 scripts/check_classroom_revision.py
Rscript materials/lab04/verifica_lab04.R
quarto render
```

I test Python usano cartelle temporanee e non modificano `results/`. Il test R genera a sua volta i due gruppi di output temporanei e legge quelli nella traccia. Lasciare assenti `results/lab04/annotazione_fagi` e `results/lab04/annotazione_batteri` nella copia consegnata agli studenti.

La revisione locale verifica i programmi Python, gli input, i referti e la struttura delle pagine. Il collaudo con R/RStudio, Quarto e browser deve essere eseguito sulla postazione che dispone di questi programmi; non è sostituito dall'anteprima Pandoc.
