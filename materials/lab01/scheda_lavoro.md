# Quaderno di lavoro · LAB 01

Salva la tua copia in results/lab01/scheda_lavoro.md.
I dati originali restano nelle cartelle del corso.

## 1. Orientarsi nel terminale

Percorso completo della cartella del corso:

Comando usato per raggiungere raw_fastqc partendo da figures:

Comando, opzioni e argomento in "ls -lh raw_fastqc":

Numero di file FASTQ:
Numero di campioni:
Numero di file R2:

Un errore incontrato e il controllo che mi ha aiutato a risolverlo:

## 2. FASTQ e controllo qualità

Quante righe servono per leggere due record FASTQ? Perché?

Che cosa cambia fra gli identificativi dei primi record R1 e R2?
Che cosa rimane uguale?

| Campione/mate | Numero reads | Lunghezza | Esito qualità per base | Tratto del grafico da controllare |
|---|---|---|---|---|
| S1 R1 | | | | |
| S1 R2 | | | | |
| S2 R1 | | | | |
| S2 R2 | | | | |

Il report o modulo usato per i conteggi:

Il report o modulo usato per la qualità:

Una proposta motivata dopo aver letto il profilo R2:

## 3. Report AmpWrap

Cartella in cui ho scritto l'output:

| Fase | S1 | S2 |
|---|---|---|
| raw_reads | | |
| cutadapt | | |
| filtered | | |
| merged | | |
| nonchim | | |

Ritenzione complessiva di S2:
Numeratore:
Denominatore:
Calcolo:
Significato della percentuale:

Ritenzione dalle letture unite alle non chimeriche:
S1:
S2:
Perché non uso lo stesso denominatore del calcolo precedente?

Quale denominatore devo usare per non confondere il QC sui FASTQ
disponibili con il report del run AmpWrap preparato?

## 4. ASV e tassonomia

Numero di righe della tabella dei conteggi:
Numero di ASV:
Perché i due valori differiscono?

| ASV | S1 | S2 | Rango più specifico assegnato | Nome assegnato | Osservazioni |
|---|---|---|---|---|---|
| ASV_36 | | | | | |
| ASV_58 | | | | | |
| ASV_3 | | | | | |
| ASV_5 | | | | | |

Percentuale di ASV_58 in S1:
Percentuale di ASV_58 in S2:

Che differenza c'è fra uno zero nei conteggi e NA in tassonomia?

Perché l'etichetta Mitochondria richiede attenzione?

## 5. Conclusione da discutere

1. Un'osservazione FastQC, con il modulo da cui proviene:

2. Una percentuale AmpWrap, con denominatore e significato:

3. Un confronto ASV tra i campioni, con la sua assegnazione:

4. Una domanda che questi dati lasciano aperta:
