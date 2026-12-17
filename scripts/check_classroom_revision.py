#!/usr/bin/env python3
"""Check the frozen local data and classroom command handoffs (Python stdlib).

No R, Quarto, FastQC, browser or genomic analysis is run by this check.
It uses temporary output directories and never modifies student results.
"""
from pathlib import Path
import csv
import hashlib
import json
import os
import re
import subprocess
import tempfile
import xml.etree.ElementTree as ET

ROOT=Path(__file__).resolve().parents[1]


def sha(path):
    h=hashlib.sha256()
    with path.open('rb') as f:
        for block in iter(lambda:f.read(1024*1024),b''): h.update(block)
    return h.hexdigest()


def records(path):
    lines=path.read_text().splitlines()
    assert len(lines)%4==0, f'Incomplete FASTQ record: {path}'
    values=[]
    for i in range(0,len(lines),4):
        name,seq,plus,quality=lines[i:i+4]
        assert name.startswith('@') and plus.startswith('+')
        assert len(seq)==len(quality)==100
        values.append((name,seq,quality))
    return values


def run(name,args,success=True):
    tool=ROOT/'tools/classroom-replay/student-bin'/name
    process=subprocess.run([str(tool),*map(str,args)],cwd=ROOT,text=True,capture_output=True,
                           env={**os.environ,'CLASSROOM_REPLAY_DURATION':'0'},timeout=30)
    assert (process.returncode==0)==success, process.stdout+'\n'+process.stderr
    return process


def main():
    checked=0
    for line in (ROOT/'env/classroom-data.sha256').read_text().splitlines():
        if not line.strip() or line.startswith('#'):continue
        expected,filename=line.split(maxsplit=1)
        path=ROOT/filename.lstrip(' *')
        assert path.is_file(), f'Missing: {path}'
        assert sha(path)==expected, f'Changed checksum: {path}'
        checked+=1
    print(f'PASS: {checked} frozen file checksums')

    workflow=ROOT/'materials/lab03/workflow'
    contigs={}
    name=None
    for line in (workflow/'contigs.fasta').read_text().splitlines():
        if line.startswith('>'):
            name=line[1:].split()[0]; contigs[name]=''
        else:contigs[name]+=line.strip()
    lengths=sorted(map(len,contigs.values()),reverse=True)
    assert lengths==[1200,800,600]
    total=sum(lengths)
    half=total/2
    cumul=0
    for rank,length in enumerate(lengths,1):
        cumul+=length
        if cumul>=half:
            n50,l50=length,rank;break
    metrics=dict(csv.reader((workflow/'report.tsv').open(),delimiter='\t'))
    assert int(metrics['Total length'])==total==2600
    assert int(metrics['N50'])==n50==800
    assert int(metrics['L50'])==l50==2
    gc=100*sum(s.count('G')+s.count('C') for s in contigs.values())/total
    assert abs(float(metrics['GC (%)'])-gc)<.005
    mate1,mate2=records(workflow/'W01_R1.fastq'),records(workflow/'W01_R2.fastq')
    assert len(mate1)==len(mate2)==180
    for a,b in zip(mate1,mate2):
        assert a[0][:-2]==b[0][:-2] and a[0].endswith('/1') and b[0].endswith('/2')
        ci=re.search(r'_c(\d+)_',a[0]).group(1)
        sequence=contigs['W01_contig_'+ci]
        right=b[1].translate(str.maketrans('ACGT','TGCA'))[::-1]
        assert any(sequence[start:start+100]==a[1] and sequence[start+150:start+250]==right
                   for start in range(len(sequence)-249))
    print('PASS: 180 paired FASTQ records, fragment orientation and assembly statistics')

    with tempfile.TemporaryDirectory(prefix='micromol-check-') as td:
        out=Path(td)
        run('ampwrap',['short','--help'])
        run('ampwrap',['short','-i',ROOT/'raw_fastqc','-o',out/'ampwrap'])
        for p in (ROOT/'short_test_output/results').iterdir():
            if p.is_file():assert sha(p)==sha(out/'ampwrap/results'/p.name)
        run('ampwrap',['short','-i',ROOT/'raw_fastqc','-o',out/'ampwrap'],success=False)
        run('ampwrap',['short','-i',out/'missing','-o',out/'bad'],success=False)
        run('spades.py',['-1',workflow/'W01_R1.fastq','-2',workflow/'W01_R2.fastq','-o',out/'assembly'])
        run('quast.py',['-o',out/'quast',out/'assembly/contigs.fasta'])
        assert sha(out/'assembly/contigs.fasta')==sha(workflow/'contigs.fasta')
        assert sha(out/'quast/report.tsv')==sha(workflow/'report.tsv')
        altered=out/'changed.fastq'
        original=(workflow/'W01_R1.fastq').read_text()
        i=original.index('\n')+1
        altered.write_text(original[:i]+('A' if original[i]!='A' else 'C')+original[i+1:])
        run('spades.py',['-1',altered,'-2',workflow/'W01_R2.fastq','-o',out/'wrong'],success=False)
        run('quast.py',['-o',out/'quast',out/'assembly/contigs.fasta'],success=False)
        old=ROOT/'tools/classroom-replay/fixtures/lab03/contigs.fasta'
        run('quast.py',['-o',out/'legacy',old],success=False)
        trimmed = out / 'trim'
        log = run('fastp',['-i',workflow/'raw_reads','-o',trimmed]).stdout
        run('fastp',['-i',workflow/'raw_reads','-o',trimmed],success=False)
        with (trimmed/'riepilogo.csv').open() as f:
            report=list(csv.DictReader(f))
        with (ROOT/'materials/lab03/registro_campioni.csv').open() as f:
            samples=[row['sample_id'] for row in csv.DictReader(f)]
        assert [row['sample_id'] for row in report]==samples
        for row in report:
            assert row['sample_id'] in log
            for mate in ('R1','R2'):
                fastq=trimmed/f"{row['sample_id']}_{mate}.fastq.gz"
                assert fastq.is_file()
                with __import__('gzip').open(fastq,'rt') as handle:
                    assert sum(1 for _ in handle)//4 == int(row['reads_out'])//2
            for key in ('reads','bp'):
                before,after,removed=(int(row[key+suffix]) for suffix in ('_in','_out','_removed'))
                assert before==after+removed
                assert row[key+'_retained_pct']==f'{100*after/before:.2f}'
        panel=out/'data'/'assembly'
        panel.parent.mkdir()
        for sample in samples:
            run('spades.py',['-1',trimmed/f'{sample}_R1.fastq.gz','-2',trimmed/f'{sample}_R2.fastq.gz','-o',panel/sample])
            assert (panel/sample/'contigs.fasta.gz').is_file()
        (trimmed/'P01_R1.fastq.gz').write_text('altered')
        run('spades.py',['-1',trimmed/'P01_R1.fastq.gz','-2',trimmed/'P01_R2.fastq.gz','-o',out/'invalid'/'P01'],success=False)
        assert not (out/'invalid'/'P01').exists()

        # Accept the previous flat SPAdes layout as well as sample subfolders.
        flat = out/'legacy_assembly'
        flat.mkdir()
        for sample in samples:
            (flat/f'{sample}.fasta.gz').symlink_to(ROOT/f'materials/lab03/caso_ristorante/genomes/{sample}.fasta.gz')
        for name,args in [
            ('quast.py',['-o',out/'legacy_quast',flat]),
            ('gtdbtk',['classify_wf','--genome_dir',flat,'--out_dir',out/'legacy_taxonomy']),
            ('mlst',['-i',flat,'-o',out/'legacy_mlst']),
            ('VF-Annotator',['-i',flat,'-o',out/'legacy_vf']),
            ('snp-finder',['-i',flat,'-o',out/'legacy_snp']),
        ]:
            run(name,args)
        print('PASS: QUAST, GTDB-Tk, MLST, VF-Annotator and SNP-Finder accept the earlier flat layout')
    print('PASS: AmpWrap and assembly/report handoffs, altered input and overwrite rejection')

    with (ROOT/'downloads/lab03/case_snp_distances.csv').open() as f:
        rows=list(csv.reader(f))
    ids=rows[0][1:]
    matrix={r[0]:dict(zip(ids,map(int,r[1:]))) for r in rows[1:]}
    assert len(ids)==len(matrix)==10
    assert all(matrix[a][b]==matrix[b][a] for a in ids for b in ids)
    assert all(matrix[a][a]==0 for a in ids)
    assert (matrix['P01']['F01'],matrix['P02']['F01'],matrix['P01']['E01'])==(2,0,15)
    with (ROOT/'data-curation/lab04/lab04_host_range_verified.csv').open() as f:
        rows=list(csv.reader(f))
    cells=[v for row in rows[1:] for v in row[1:]]
    assert len(rows)==9 and len(rows[0])==9
    assert cells.count('1')==12 and cells.count('0')==52 and len(cells)==64
    print('PASS: fixed LAB03 case matrix and preserved original LAB04 data')

    case=ROOT/'materials/lab04/caso'
    def read_case(name):
        with (case/name).open(encoding='utf-8',newline='') as handle:
            return list(csv.DictReader(handle))
    plaques=read_case('placche_B01.csv')
    genomes={r['fago']:r for r in read_case('referto_genomi.csv')}
    hosts={r['isolato']:r for r in read_case('risposte_ospiti.csv')}
    defenses={r['isolato']:r for r in read_case('difese_ospiti.csv')}
    assert set(hosts)==set(defenses)=={'B01','B02','B03','B04'}
    for row in plaques:
        assert int(hosts['B01'][row['fago']])==int(int(row['placche_B01'])>0)
    candidates=[r['fago'] for r in plaques if int(r['placche_B01'])>0
                and genomes[r['fago']]['modulo_lisogenia']=='non_rilevato']
    assert candidates==['Fago B']
    assert [r for r in hosts if int(hosts[r]['Fago B'])]==['B01','B04']
    assert defenses['B02']['CRISPR_Cas']==defenses['B04']['CRISPR_Cas']=='1'
    assert hosts['B02']['Fago B']!=hosts['B04']['Fago B']
    assert 'B05' not in hosts
    ns={'s':'http://www.w3.org/2000/svg'}
    figure=ET.parse(ROOT/'figures/lab04/caso_placche_B01.svg')
    groups={g.attrib['data-case']:g for g in figure.findall('.//s:g[@data-case]',ns)}
    for row in plaques:
        symbols=groups[row['fago']].findall('s:circle[@class="plaque"]',ns)
        assert len(symbols)==int(row['placche_B01'])
    assert not groups['controllo'].findall('s:circle[@class="plaque"]',ns)
    figure=ET.parse(ROOT/'figures/lab04/caso_PB_ospiti.svg')
    for group in figure.findall('.//s:g[@data-case]',ns):
        symbols=group.findall('s:circle[@class="plaque"]',ns)
        assert bool(symbols)==bool(int(hosts[group.attrib['data-case']]['Fago B']))
    manifest=json.loads((case/'figure_manifest.json').read_text())
    for item in manifest['files']: assert sha(ROOT/item['path'])==item['sha256']
    print('PASS: integrated LAB04 dossier, figures and decisions agree across files')

    with tempfile.TemporaryDirectory(prefix='micromol-annotation-') as td:
        out=Path(td)
        for command,group,directory,filename in (
            ('phage-annotate','phages','fagi','referto_genomi.csv'),
            ('defense-scan','bacteria','batteri','difese_ospiti.csv'),
        ):
            run(command,['--help'])
            run(command,['-i',ROOT/'materials/lab04/genomes'/group,'-o',out/directory])
            assert (out/directory/filename).read_bytes()==(case/filename).read_bytes()
            provenance=json.loads((out/directory/'provenance.json').read_text())
            assert provenance['analysis_executed'] is False
            for name,expected in provenance['output_sha256'].items():
                assert sha(out/directory/name)==expected
    print('PASS: LAB04 commands produce the case CSVs used by R, with verifiable provenance')

    for num in range(1,5):
        page=next(ROOT.glob(f'lab-0{num}-*.qmd'))
        source=page.read_text()
        assert 'mission-duration' not in source
        assert not re.search(r'\b\d+\s*(?:min\b|minuti\b)',source,re.I)
        assert 'data-evidence' not in source and 'lab-investigation.js' not in source
        assert 'data-quiz' in source and 'data-quiz-feedback' in source
        before_mission=source.split('<details class="mission-card"',1)[0]
        assert re.search(r'^## .+|<h2\b',before_mission,re.M),f'Missing introduction: {page}'
    for page in ROOT.glob('*.qmd'):
        assert not re.search(r'\bdocent\w*|\b\d+\s*(?:min\b|minuti\b)',page.read_text(),re.I),page
    print('PASS: four introductory sections, no student timing labels, formative-only questions')
    print('NOT RUN here: R/RStudio, FastQC/MultiQC, Quarto and graphical browser checks.')


if __name__=='__main__':
    main()
