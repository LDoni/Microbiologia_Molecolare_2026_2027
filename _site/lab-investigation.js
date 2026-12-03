/* Lesson questions and feedback. */
document.addEventListener('DOMContentLoaded', () => {
 const host=document.querySelector('[data-investigation]'); if(!host)return;
 const lab=host.dataset.investigation;
 const en=()=>document.documentElement.classList.contains('lang-en');
 const t=(a,b)=>en()?b:a;
 let questions=lab==='03'?[
 ['La somiglianza genomica prova la fonte?|Does genomic similarity prove the source?', ['No|No','Sì|Yes'],0,'Servono dati epidemiologici indipendenti.|Independent epidemiological evidence is required.'],
 ['Prima degli SNP, quale informazione distingue le possibili fonti?|Before SNP results, what distinguishes possible sources?', ['Origine e data di raccolta dei campioni|Sample origin and collection date','Solo bootstrap filogenetico|Only phylogenetic bootstrap'],0,'Il registro permette di formulare ipotesi alternative prima dell’analisi genomica.|The sample register supports alternative hypotheses before genomic analysis.'],
 ['I FASTQ sintetici E03 corrispondono a quale campione del registro?|In the practical, the synthetic E03 FASTQ correspond to which case sample?', ['E03, scarico del lavello|E03, sink drain','P01, paziente A|P01, patient A'],0,'Il workflow di prova usa E03: il suo report QC non si applica automaticamente ai pazienti.|The teaching workflow uses E03, so its QC cannot be used for patient isolates.'],
 ['Dopo il replay di assembly, quale file devi passare a QUAST?|After assembly replay, which file should be given to QUAST?', ['contigs.fasta|contigs.fasta','report.tsv|report.tsv'],0,'QUAST prende un assembly FASTA in input; report.tsv è un risultato di QUAST.|QUAST receives an assembly FASTA; report.tsv is QUAST output.'],
 ['Differenza di lunghezza tra P01 ed E03 (bp) nel CSV QUAST?|Difference in assembly length between P01 and E03 (bp) in QUAST CSV?',4287,4287,'5528136 - 5523849 = 4287 bp; la differenza non prova quale assembly sia più corretto.|5528136 - 5523849 = 4287 bp; the difference does not establish which assembly is more accurate.'],
 ['Entrambi gli assembly sono su 1 contig: che cosa possiamo dedurre?|Both assemblies have one contig: what can we infer?', ['Sono molto continui ma la correttezza resta da verificare|They are contiguous but accuracy still needs assessment','Sono necessariamente identici e senza errori|They are necessarily identical and error-free'],0,'Un solo contig e un N50 alto misurano continuità, non assenza di errori.|One contig and high N50 measure contiguity, not absence of errors.'],
 ['Distanza P01–F01 (SNP)?|P01–F01 distance (SNP)?',2,2,'La matrice validata riporta 2.|The validated matrix reports 2.'],
 ['Distanza P02–F01 (SNP)?|P02–F01 distance (SNP)?',0,0,'La matrice riporta zero differenze core; i genomi completi possono differire.|The matrix reports zero core differences; complete genomes may differ.'],
 ['Dopo le nuove testimonianze, quale dato manca per valutare un’associazione alimentare?|After the new interviews, what data are missing to evaluate a food association?', ['Esposizioni e sintomi negli altri clienti|Exposures and symptoms among other diners','Solo una scala cromatica diversa per l’albero|Only a different colour scale for the tree'],0,'Serve un confronto epidemiologico indipendente tra esposti e non esposti.|Independent epidemiological comparisons of exposed and unexposed diners are needed.'],
 ['Quale interpretazione integra F01, P01, P02 e la testimonianza?|Which interpretation integrates F01, P01, P02 and the interview?', ['F01 è compatibile con il gruppo clinico, senza direzione certa|F01 is compatible with the clinical group, without a certain direction','F01 è la fonte dimostrata e la direzione è certa|F01 is the proven source and direction is certain'],0,'Le distanze 0-2 SNP e i metadati sostengono compatibilità, non una prova unica di causalità.|Distances of 0-2 SNP and metadata support compatibility, not conclusive source attribution.']
 ]:[
 ['Quante osservazioni nel pannello?|How many panel observations?',64,64,'8 × 8 = 64.'],['Cella vuota nella fonte completa?|A blank in the full source?', ['Non testata|Untested','Negativa|Negative'],0,'Assenza di misura non significa assenza di interazione.|Missing measurement is not a negative interaction.'],
 ['Quanti positivi?|How many positives?',12,12,'Il subset verificato contiene 12 positivi.|The verified subset contains 12 positives.'],['Quanti negativi?|How many negatives?',52,52,'64 − 12 = 52.'],
 ['Massima copertura di una coppia?|Maximum hosts covered by a pair?',4,4,'La tabella delle coppie riporta massimo 4/8.|The pairs table reports a maximum of 4/8.'],['Quanti ID hanno un match genomico esatto?|How many IDs have an exact genome match?',5,5,'Solo cinque nomi sono verificati nell’archivio.|Only five names are verified in the archive.'],
 ['PA14/DMS3 e Klebsiella sono lo stesso esperimento?|Are PA14/DMS3 and Klebsiella one experiment?', ['No|No','Sì|Yes'],0,'I sistemi sperimentali sono separati.|These experimental systems are separate.'],['Una corrispondenza spacer basta a provare immunità?|Does a spacer match alone prove immunity?', ['No|No','Sì|Yes'],0,'Contano PAM, seed e contesto funzionale.|PAM, seed and functional context matter.'],
 ['Numero minimo di fagi per coprire il subset?|Minimum phages covering the subset?',6,6,'Le combinazioni minime verificate contengono sei fagi.|Verified minimum combinations contain six phages.'],['Host range dimostra efficacia clinica?|Does host range prove clinical efficacy?', ['No|No','Sì|Yes'],0,'Il saggio misura interazioni nelle condizioni osservate.|The assay records interactions under observed conditions.']];
 const config = window.MM_LABS?.[lab];
 if (config) questions = config.questions;
 const split = text => text.split('|')[en() ? 1 : 0] || text.split('|')[0];
 const answers = {};
 const missions = host.querySelectorAll('details[data-evidence]');

 function drawQuestions() {
   const title = config ? split(config.title) : lab === '03'
     ? t('Indagine genomica di un focolaio', 'Genomic Outbreak Investigation')
     : t('Interazioni fago–ospite', 'Phage–Host Interactions');
   document.title = `LAB ${lab} · ${title}`;

   for (const mission of missions) {
     const body = mission.querySelector('.mission-body');
     body.querySelector('.mission-questions')?.remove();
     const quiz = document.createElement('div');
     quiz.className = 'mission-questions';
     const index = Number(mission.dataset.evidence) * 2;
     const questionCount = Number(mission.dataset.questionCount ?? 2);

     for (const [offset, question] of questions.slice(index, index + questionCount).entries()) {
       const questionIndex = index + offset;
       const [label, options, correct, explanation] = question;
       const form = document.createElement('form');
       form.className = 'formative-question';
       const numeric = typeof options === 'number';
       const input = numeric
         ? `<input type="number" step="any" required aria-label="${t('Risposta numerica', 'Numerical answer')}">`
         : options.map((option, value) => `<label><input required type="radio" name="answer" value="${value}"> ${split(option)}</label><br>`).join('');
       form.innerHTML = `<fieldset><legend></legend>${input}<button>${t('Verifica / riprova', 'Check / practise')}</button><p role="status"></p></fieldset>`;
       form.querySelector('legend').textContent = split(label);

       const feedback = () => {
         if (!Object.hasOwn(answers, questionIndex)) return;
         const prefix = answers[questionIndex] ? t('Corretto. ', 'Correct. ') : t('Rivedi le evidenze. ', 'Review the evidence. ');
         form.querySelector('[role=status]').textContent = prefix + split(explanation);
       };
       feedback();
       form.addEventListener('submit', event => {
         event.preventDefault();
         const selected = form.querySelector(numeric ? 'input' : 'input:checked');
         answers[questionIndex] = Number(selected.value) === correct;
         feedback();
       });
       quiz.append(form);
     }
     body.append(quiz);
   }
 }
 drawQuestions();
 new MutationObserver(drawQuestions).observe(document.documentElement, { attributes: true, attributeFilter: ['class'] });
});
