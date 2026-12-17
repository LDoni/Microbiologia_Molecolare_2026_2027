# Provenienza del fascicolo LAB04

Questo fascicolo è un caso didattico costruito per collegare lettura delle placche,
valutazione di un referto genomico e confronto fra ospiti. Fago A, Fago B, Fago C e B01-B05 sono i nomi mostrati nel fascicolo. I file FASTA mantengono i codici tecnici PA, PB e PC, associati rispettivamente a Fago A, Fago B e Fago C. I CSV contengono valori scelti per l'esercizio;
non sono misure di laboratorio, output di DefenseFinder o annotazioni ricavate
da sequenze di questi campioni. Non esiste un accession genomico associato.

## Input e referti delle interfacce da terminale

I comandi d'aula `phage-annotate` e `defense-scan` usano gli input in
`materials/lab04/genomes/` e consegnano i referti prestabiliti in
`tools/classroom-replay/fixtures/lab04/`. I sette FASTA contengono sequenze
artificiali compatte: 12.000 basi per Fago A/Fago B/Fago C e 24.000 per B01-B04. Servono a
riconoscere il formato FASTA e a specificare gli input del comando. Non sono
genomi biologici completi e le annotazioni non sono inferite dalle loro basi.

I report funzionali descrivono pochi moduli, senza coordinate, sottotipi,
accession o punteggi di ricerca. Le voci generali sono etichette predisposte
per la lettura del file; le voci su lisogenia e difese seguono esattamente i CSV
del fascicolo. `defense_systems.tsv` elenca soltanto i sistemi riportati come
rilevati. Per B01 contiene la sola intestazione; `difese_ospiti.csv` conserva
invece la riga B01 con i due zeri. Nessuna di queste voci determina da sola il
risultato dell'interazione con il fago.

`scripts/lab04/prepare_annotation_examples.py` riproduce gli stessi input e
referti senza database, programmi bioinformatici o accesso alla rete. Il
manifest registra SHA-256 dei FASTA, delle tabelle sorgenti e dei file di
risultato. B05 non ha un input o un referto registrato, perché nel fascicolo
resta in attesa di test.

## Figure e fonti concettuali

Le figure sono schemi originali. I cerchi chiari rappresentano placche per la
lettura della figura, non fotografie o immagini sperimentali. I blocchi delle
mappe rappresentano gruppi funzionali, senza coordinate o lunghezze biologiche.
Le figure dei risultati sono generate dagli stessi CSV letti dagli studenti.

Il caso è ispirato a concetti documentati nelle fonti seguenti. Queste fonti non
sono l'origine dei valori del fascicolo:

- *Characterization of Temperate LPS-Binding Bordetella
  avium Phages That Lack Superinfection Immunity*, Microbiology Spectrum (2023),
  https://doi.org/10.1128/spectrum.03702-22. Esempio sperimentale di placche chiare
  e comportamento temperato: l'aspetto delle placche non determina da solo il ciclo.
- Tesson et al., *Systematic and quantitative view of the antiviral arsenal of
  prokaryotes*, Nature Communications (2022),
  https://doi.org/10.1038/s41467-022-30269-9. DefenseFinder identifica sistemi
  conosciuti sulla base del contenuto genomico; non misura il risultato di una
  specifica interazione fago-ospite.
- Doron et al., *Systematic discovery of antiphage defense systems in the
  microbial pangenome*, Science (2018), https://doi.org/10.1126/science.aar4120.
  Diversità dei sistemi di difesa batterici.

Decisioni dell'esercizio: Fago A e Fago B producono placche su B01; il referto di Fago A
segnala un modulo di lisogenia, quindi nel criterio adottato dal caso resta Fago B
come candidato da approfondire. Non si dichiara Fago B sicuro o clinicamente efficace.
Fago B produce placche su B01 e B04; nessuna placca è osservata su B02 e B03 nei test
riportati. Fago C resta candidato per B03; Fago B e Fago C restano entrambi candidati per B04,
senza un dato che permetta di preferire uno dei due. CRISPR-Cas è annotato sia in B02 sia in B04. Questa scelta impedisce
di insegnare una falsa equivalenza fra presenza di un sistema e resistenza a
qualsiasi fago. La causa degli esiti non è determinata dai CSV.

Il conteggio iniziale di 12 o 9 placche serve a leggere la figura. Non viene
convertito in titolo, dose, percentuale di efficacia o superiorità terapeutica.
I controlli dei preparati sono indicati come positivi sui rispettivi ospiti
di riferimento; il controllo senza fago su B01 non presenta placche.

Il precedente pannello PhageHostLearn e il caso PA14 della letteratura restano
nei materiali originali della repository. Non sono stati rietichettati come
PA/PB/PC o B01-B05 e non sono usati come prova di questo caso costruito.

## Screening e composizione funzionale

Le 3.000 righe di `materials/lab04/phage_screening.csv` sono sintetiche. B01 è il contesto dello screening nel fascicolo. Il CSV riporta un esito qualitativo assegnato, senza protocollo o soglia. PH0572, PH1843 e PH2761 corrispondono rispettivamente a Fago A, Fago B e Fago C. La consegna salva un CSV locale. I profili dei fagi Fago A, Fago B e Fago C (90, 90 e 70 CDS) sono indipendenti dai tre candidati.
