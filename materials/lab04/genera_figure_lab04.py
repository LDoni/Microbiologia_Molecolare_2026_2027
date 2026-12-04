from pathlib import Path
import csv, json, hashlib, html, re
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.colors import ListedColormap, BoundaryNorm
from matplotlib.patches import Patch

root = Path(__file__).resolve().parents[2]
figs = root/'figures/lab04'
mat = root/'materials/lab04'
figs.mkdir(exist_ok=True, parents=True)
mat.mkdir(exist_ok=True, parents=True)
plt.rcParams.update({'svg.fonttype':'none', 'svg.hashsalt':'micromol-lab04-it-v1', 'font.family':'DejaVu Sans', 'font.size':12})
with (root/'data-curation/lab04/lab04_host_range_verified.csv').open() as f:
    rows = list(csv.DictReader(f))
names = list(rows[0])[1:]
hosts = [x['host_id'] for x in rows]
a = np.array([[int(row[n]) for n in names] for row in rows])
fig,ax=plt.subplots(figsize=(11.6,7.3))
ax.imshow(a, cmap=ListedColormap(['#e9edf0','#146783']), vmin=0, vmax=1, aspect='auto')
ax.set_xticks(range(len(names)), labels=names, rotation=35, ha='right')
ax.set_yticks(range(len(hosts)), labels=hosts)
ax.set_xlabel('Fagi', labelpad=12)
ax.set_ylabel('Isolati batterici', labelpad=12)
ax.set_title('Il risultato di ogni coppia fago–isolato',loc='left',pad=18,fontsize=18,fontweight='bold')
for i in range(len(hosts)):
    for j in range(len(names)):
        ax.text(j,i,str(a[i,j]),ha='center',va='center',color='white' if a[i,j] else '#3f4a54', fontsize=13)
ax.set_xticks(np.arange(-.5,8,1), minor=True)
ax.set_yticks(np.arange(-.5,8,1), minor=True)
ax.grid(which='minor', color='white', linewidth=2)
ax.tick_params(which='minor', bottom=False, left=False)
for s in ax.spines.values():s.set_visible(False)
fig.legend(handles=[Patch(facecolor='#146783',label='1 · test positivo'),Patch(facecolor='#e9edf0',label='0 · test negativo')],loc='upper right',bbox_to_anchor=(.975,.99),frameon=False,fontsize=11)
fig.tight_layout(rect=(0,0,1,.95))
fig.savefig(figs/'lab04_matrice_it.svg',metadata={'Date':'2026-12-03', 'Description':'Fonte: subset locale verificato di PhageHostLearn. Ogni cella contiene il valore originale del CSV. Non sono presenti celle mancanti nel subset.'})
plt.close(fig)
with (root/'data-curation/lab04/derived/phage_genome_inventory.csv').open() as f: inv=list(csv.DictReader(f))
present=[r for r in inv if r['archive_status']=='present']
fig,ax=plt.subplots(figsize=(10.5,4.6))
y=np.arange(len(present))
vals=[int(r['length_bp'])/1000 for r in present]
ax.barh(y,vals,color='#146783',height=.6)
ax.set_yticks(y,labels=[r['phage_id'] for r in present]);ax.invert_yaxis()
ax.set_xlim(0,132)
for k,v in enumerate(vals):ax.text(v+1.8,k,f'{v:.3f}'.replace('.',',')+' kb',va='center',fontsize=11)
ax.set_xlabel('Lunghezza della sequenza disponibile (kb)')
ax.set_title('Cinque identificativi associati a una sequenza',loc='left',pad=14,fontsize=17,fontweight='bold')
for s in ['top','right','left']:ax.spines[s].set_visible(False)
ax.grid(axis='x',alpha=.15);ax.set_axisbelow(True)
fig.tight_layout()
fig.savefig(figs/'lab04_genomi_it.svg',metadata={'Date':'2026-12-03', 'Description':'Dati: data-curation/lab04/derived/phage_genome_inventory.csv. Soltanto i cinque ID con corrispondenza esatta. Non è una mappa di annotazione genica.'})
plt.close(fig)

common='''<style>text{font-family:DejaVu Sans,Arial,sans-serif;fill:#173344}.h{font-size:26px;font-weight:700}.s{font-size:19px}.b{font-size:21px;font-weight:700}.small{font-size:17px}.num{font-size:28px;font-weight:700}</style>'''
plate='''<svg xmlns="http://www.w3.org/2000/svg" width="1060" height="470" viewBox="0 0 1060 470" role="img" aria-labelledby="title desc"><title id="title">Da un'osservazione alla tabella</title><desc id="desc">Tre esempi schematici: un segnale visibile è registrato come 1; assenza di segnale come 0; test non eseguito come NA. Non sono fotografie o risultati del pannello.</desc>'''+common+'''
<rect width="1060" height="470" rx="18" fill="#f5f8fa"/>
<text x="38" y="46" class="h">Che cosa significa una cella?</text>
<text x="38" y="77" class="s">Schema di lettura di un test su un tappeto batterico</text>
<circle cx="180" cy="210" r="87" fill="#d5e4ce" stroke="#75898a" stroke-width="3"/>
<circle cx="180" cy="210" r="35" fill="#f6f7ed" stroke="#a0ae99" stroke-width="2"/>
<text x="180" y="333" class="b" text-anchor="middle">Segnale osservato</text>
<text x="180" y="379" class="num" text-anchor="middle">1</text>
<circle cx="530" cy="210" r="87" fill="#d5e4ce" stroke="#75898a" stroke-width="3"/>
<text x="530" y="333" class="b" text-anchor="middle">Segnale non osservato</text>
<text x="530" y="379" class="num" text-anchor="middle">0</text>
<circle cx="880" cy="210" r="87" fill="none" stroke="#a9b5bd" stroke-width="3" stroke-dasharray="8 7"/>
<text x="880" y="221" class="h" text-anchor="middle">?</text>
<text x="880" y="333" class="b" text-anchor="middle">Test non eseguito</text>
<text x="880" y="379" class="num" text-anchor="middle">NA</text>
<text x="38" y="438" class="small">Un risultato negativo richiede un test. Una misura mancante non è un risultato negativo.</text>
</svg>'''
def portable_typography(svg):
    svg=svg.replace('<text ', '<text font-family="DejaVu Sans,Arial,sans-serif" fill="#173344" ')
    for cls,size,weight in [('h',26,700),('s',19,400),('b',21,700),('small',17,400),('num',28,700)]:
        svg=svg.replace('class="'+cls+'"', f'font-size="{size}" font-weight="{weight}"')
    svg=re.sub(r'<text[^>]+style="fill:white"[^>]*>', lambda m: m.group(0).replace('fill="#173344"', 'fill="#ffffff"').replace('style="fill:white"', ''), svg)
    return svg
(figs/'lab04_test_schema_it.svg').write_text(portable_typography(plate))
crispr='''<svg xmlns="http://www.w3.org/2000/svg" width="1060" height="630" viewBox="0 0 1060 630" role="img" aria-labelledby="title desc"><title id="title">CRISPR: dove si trovano spacer e protospacer</title><desc id="desc">Nel DNA batterico le ripetizioni CRISPR si alternano agli spacer. Uno spacer contribuisce alla sequenza di una guida RNA associata a proteine Cas. Nel DNA bersaglio si trova il protospacer, vicino a un PAM nei sistemi che lo richiedono. Lo schema è concettuale e non rappresenta sequenze del dataset.</desc>'''+common+'''
<defs><marker id="arrow" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path d="M 0 0 L 10 5 L 0 10 z" fill="#527182"/></marker></defs>
<rect width="1060" height="630" rx="18" fill="#f5f8fa"/>
<text x="38" y="47" class="h">Una memoria nel batterio, un bersaglio nel fago</text>
<text x="38" y="86" class="s">Spacer, guida e protospacer occupano posizioni diverse</text>
<text x="38" y="142" class="b">DNA del batterio · array CRISPR</text>
<line x1="43" y1="191" x2="1010" y2="191" stroke="#173344" stroke-width="3"/>
<rect x="75" y="168" width="105" height="46" rx="6" fill="#c9d5dd"/><text x="127" y="197" class="small" text-anchor="middle">repeat</text>
<rect x="180" y="168" width="160" height="46" rx="6" fill="#146783"/><text x="260" y="197" class="s" text-anchor="middle" style="fill:white">spacer A</text>
<rect x="340" y="168" width="105" height="46" rx="6" fill="#c9d5dd"/><text x="392" y="197" class="small" text-anchor="middle">repeat</text>
<rect x="445" y="168" width="160" height="46" rx="6" fill="#dcb36e"/><text x="525" y="197" class="s" text-anchor="middle">spacer B</text>
<rect x="605" y="168" width="105" height="46" rx="6" fill="#c9d5dd"/><text x="657" y="197" class="small" text-anchor="middle">repeat</text>
<rect x="710" y="168" width="160" height="46" rx="6" fill="#91b9aa"/><text x="790" y="197" class="s" text-anchor="middle">spacer C</text>
<rect x="870" y="168" width="105" height="46" rx="6" fill="#c9d5dd"/><text x="922" y="197" class="small" text-anchor="middle">repeat</text>
<path d="M260 220 L260 268" stroke="#527182" stroke-width="3"/><path d="M252 267 L268 267 L260 280 Z" fill="#527182"/>
<text x="306" y="256" class="small">trascrizione e processamento</text>
<rect x="110" y="289" width="440" height="66" rx="20" fill="#e0edf3" stroke="#6e9aaf" stroke-width="2"/>
<text x="330" y="330" class="b" text-anchor="middle">guida RNA + proteine Cas</text>
<path d="M330 363 L330 415" stroke="#527182" stroke-width="3"/><path d="M322 414 L338 414 L330 427 Z" fill="#527182"/>
<text x="378" y="397" class="small">riconoscimento del bersaglio</text>
<text x="38" y="460" class="b">DNA bersaglio del fago</text>
<line x1="45" y1="501" x2="640" y2="501" stroke="#173344" stroke-width="3"/>
<rect x="150" y="478" width="360" height="46" rx="5" fill="#146783"/><text x="330" y="507" class="s" style="fill:white" text-anchor="middle">protospacer</text>
<rect x="515" y="478" width="105" height="46" rx="5" fill="#dcb36e"/><text x="567" y="507" class="s" text-anchor="middle">PAM</text>
<text x="660" y="494" class="small">Il PAM è vicino al bersaglio</text><text x="660" y="519" class="small">nei sistemi che lo richiedono.</text>
<text x="38" y="579" class="s">Acquisizione: aggiungere memoria. Interferenza: usare una guida già presente.</text>
<text x="38" y="608" class="small">La presenza di un sistema CRISPR-Cas non prova protezione contro qualunque fago.</text>
</svg>'''
(figs/'lab04_crispr_schema_it.svg').write_text(portable_typography(crispr))
print('matrix shape',a.shape,'positive',a.sum(),'negative',(a==0).sum())
print('lengths',vals)
