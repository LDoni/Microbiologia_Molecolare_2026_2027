# LAB03 - Scheda di lavoro

## Prima dei risultati genomici

1. Quali campioni appartengono ai pazienti? Quali sono alimenti, superfici e confronti d'archivio?
2. Quale informazione manca nel registro per collegare i prelievi ai pasti?

## Workflow e controllo dei risultati

| Passaggio | Input | Output da annotare |
|---|---|---|
| fastp | Coppie R1/R2 del pannello | Per P01 e P02: reads mantenute (%) e basi mantenute (%) |
| SPAdes | Reads filtrate R1/R2 | Cartella degli assemblaggi e file FASTA |
| QUAST | FASTA degli assemblaggi | Lunghezza totale, numero di contig, N50 e L50 |
| GTDB-Tk | Assemblaggi | Genere e specie riportati |
| MLST | Assemblaggi | ST e risultato del locus mostrato; annota che il profilo è parziale |
| VF-Annotator | Assemblaggi | Frequenza dei geni e matrice gene × isolato |
| snp-finder | Assemblaggi | Matrice delle distanze core-SNP |
| phylo-finder | Matrice core-SNP | Alberi prima e dopo il filtro riportato |


- P01 e P02, percentuali di reads e basi mantenute:
- Cartella passata da fastp a SPAdes:
- File da dare a QUAST:
- Lunghezze dei tre contig dell'esempio:
- Lunghezza totale, numero di contig, N50 e L50:
- Perché un allele MLST non è una distanza genetica:
- Una differenza tra la risoluzione MLST e quella core-SNP:
- Approfondimento – N50 di E03:
- Una proprietà che N50 non misura:
- Numero di specie riportate e numero di isolati con ST assegnato:

## Confronto genomico

| Confronto | Differenze core-SNP | Interpretazione |
|---|---:|---|
| P01 / P02 | | |
| P01 / F01 | | |
| P02 / F01 | | |
| P01 / E01 | | |
| P01 / E02 | | |
| P01 / F02 | | |

Un raggruppamento mantenuto nei due alberi:

Un raggruppamento che cambia o si dispone diversamente:

Che cosa indica il confronto prima/dopo il filtro di ricombinazione?

Che cosa non possiamo concludere da questi alberi o dal bootstrap?

Una proprietà non confrontabile direttamente tra i due alberi:

## Dopo le informazioni sui pasti

- Campione candidato:
- Due distanze dalla matrice:
- Informazione sui pasti:
- Un limite della conclusione e un dato ancora necessario per verificare la pista:

## Interpretazione dei risultati

1. In che modo il dato MLST riduce i candidati? Perché non è sufficiente da solo?
2. Quali coppie hanno la distanza core-SNP più piccola? A quali posizioni del genoma si riferisce questa misura?
3. Quali raggruppamenti restano visibili dopo il filtro di ricombinazione? Che cosa suggerisce e che cosa non dimostra?
4. Spiega con parole tue la differenza tra una distanza SNP, un supporto bootstrap e un ST.
