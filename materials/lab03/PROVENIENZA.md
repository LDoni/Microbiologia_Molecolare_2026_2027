# LAB03 · Provenienza dei dati e dei risultati

Il trimming è simulato su gruppi sintetici di coppie in `pannello.csv`. Il programma esclude i gruppi contrassegnati con `discard` e sottrae `end_mask` dalla lunghezza di ciascuna read mantenuta. I gruppi sono stati costruiti per riprodurre le percentuali dell’esercizio. I FASTQ originali dei dieci isolati non sono disponibili. `fastp -i` produce schede CSV, senza elaborare sequenze. `spades.py -i` verifica le venti schede e il riepilogo, poi crea collegamenti agli assemblaggi predisposti. Le percentuali di trimming non sono misure di qualità di questi genomi.

W01 è un esempio separato dai dieci isolati. Il registro è in `materials/lab03/registro_campioni.csv`. Il riepilogo originale `downloads/lab03/case_quast_summary.csv` riporta un contig per genoma. Per confrontare gli N50, `case_quast_classroom.csv` introduce frammentazioni a lunghezza totale invariata. I FASTA restano intatti.

Le interfacce d’aula distribuiscono risultati predisposti per assemblaggio, qualità dell’assembly, tassonomia, MLST, distanze e alberi. `phylo-finder` non ricalcola bootstrap o filtraggio della ricombinazione. `VF-Annotator` calcola le frequenze da `materials/lab03/vf_didattica.csv`, un pannello assegnato per l’esercizio senza interrogare la banca dati VFDB.
