# Pacchetto cumulativo italiano - 4 dicembre 2026

Fonti: archivio originale fornito il 3 dicembre, revisione italiana del 3 dicembre e aggiornamento LAB04 con i due comandi di annotazione. Il file v2 intermedio non era recuperabile; LAB01-03 e le schede sono stati ricostruiti dalla revisione iniziale e dalle richieste successive, non sono una copia byte per byte della v2. LAB04 è ripresa dall'ultimo pacchetto disponibile. Nessun nuovo dato scientifico è stato generato.

Le quattro pagine conservano l'impostazione per principianti, introduzioni teoriche, esercizi, figure e feedback senza punteggi. Minutaggi e riferimenti al docente sono rimossi dalle pagine degli studenti. MLST, confronto tra alberi e ricalcolo dei test statistici sono approfondimenti. I referti e le sequenze di esempio restano distinti dai dati biologici misurati.

Il pacchetto contiene tutti i file nuovi o modificati, non una seconda copia dei FASTQ già distribuiti. È destinato all'integrazione nel checkout del corso. Non pubblica il sito.

Prima di applicare: usare il controllo SHA-256. Se la copia locale contiene la v2 non recuperata o modifiche più recenti non corrispondenti agli hash noti, riconciliare i file senza forzare l'applicazione.

## Collaudo dell'integrazione del 4 dicembre 2026

Il controllo di compatibilità ha trovato 132 file da integrare e 3 già aggiornati, senza conflitti. Il backup locale è `revision-backup-20261204_104451_861603/`. Il collaudo ha usato una copia isolata del checkout in un percorso con spazi, un ambiente `micromol-aula` e nuove directory per gli output.

| Verifica | Esito |
|---|---|
| Installazione d'aula | Inizializzazione `--headless` superata. Controllati i programmi Conda, 91 checksum e i permessi di scrittura. |
| LAB 01 | Eseguiti i comandi della pagina, FastQC, MultiQC e il replay AmpWrap. Aperti i referti e le tabelle ASV. |
| LAB 02 | Eseguiti lo script guidato e i 22 blocchi R della pagina. PERMANOVA p = 0,001 e dispersione p = 0,090 concordano con i riferimenti. Transetto, gel e altre otto figure originali disponibili nella pagina. |
| LAB 03 | Eseguiti i comandi della pagina, FastQC, MultiQC, i replay SPAdes e QUAST, lo script guidato e i quattro blocchi R. |
| LAB 04 | Tutti i 16 test dei replay di annotazione sono passati. Eseguiti i comandi della pagina, lo script guidato, i nove blocchi R e la verifica dei CSV e del grafico. |
| Sito | Quarto 1.11.9 ha renderizzato dieci pagine senza avvisi. Chromium ha verificato le quattro lezioni su desktop e a 390 px, anche per apertura delle attività, quiz, copia del codice, figure e navigazione. |

Corretto il markup che lasciava alcune attività fuori dai controlli della lezione e la sovrapposizione dei pulsanti di copia. Il controllo di pubblicazione ora verifica `lab-components.js`, usato dalla revisione. Il gel è accreditato al corso originale, che non identifica le corsie come campioni SEA4BLUE.

Gli script e i blocchi R sono stati eseguiti con `Rscript --vanilla` 4.5.3. RStudio Desktop non è installato sulla macchina di test. Resta da controllare su una postazione d'aula l'avvio con l'R di Conda, l'invio delle righe alla Console e l'uso del pannello Plots.

La guida riservata al docente rimane nella copia locale ed è esclusa da Git e dal sito. La cronologia precedente conserva i materiali riservati già segnalati in `reports/final_classroom_readiness_2026.md`. Nessun commit o push effettuato.
