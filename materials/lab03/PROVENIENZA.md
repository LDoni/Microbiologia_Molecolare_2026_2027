# LAB03 · Provenienza dei dati e dei risultati

Il pannello LAB03 contiene dieci coppie di FASTQ didattici, 180 coppie per campione, nella cartella `workflow/raw_reads/`. Le sequenze derivano dal piccolo esempio W01 e sono associate a identificativi e profili di qualità predisposti per il corso; non sono reads originali dei dieci isolati. `fastp` legge i FASTQ, rimuove le basi terminali sotto la soglia Q20 e scarta le coppie con reads residue inferiori a 50 basi. Produce FASTQ filtrati R1/R2 e un riepilogo calcolato sui record processati.

Il ciclo SPAdes riceve le coppie filtrate e verifica che siano complete e appaiate. Gli assembly del fascicolo sono risultati preparati: l'interfaccia d'aula li colloca nelle rispettive cartelle di output per permettere le attività successive senza una nuova analisi genomica. I report di trimming descrivono i FASTQ didattici, non la qualità o il trimming di reads originali degli isolati.

W01 è un esempio separato dai dieci isolati. Il registro è in `materials/lab03/registro_campioni.csv`. Il riepilogo originale `downloads/lab03/case_quast_summary.csv` riporta un contig per genoma. Per confrontare gli N50, `case_quast_classroom.csv` introduce frammentazioni a lunghezza totale invariata. I FASTA restano intatti.

Le interfacce d’aula distribuiscono risultati predisposti per assemblaggio, qualità dell’assembly, tassonomia, MLST, distanze e alberi. `phylo-finder` non ricalcola bootstrap o filtraggio della ricombinazione. `VF-Annotator` calcola le frequenze da `materials/lab03/vf_didattica.csv`, un pannello assegnato per l’esercizio senza interrogare la banca dati VFDB.
