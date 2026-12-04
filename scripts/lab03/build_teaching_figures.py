#!/usr/bin/env python3
"""Draw teaching figures from the fixed classroom CSV/Newick files.
No genomic analysis is performed. The assembly diagram is a generic sketch.
"""
from pathlib import Path
import csv
import re
import xml.sax.saxutils as xml
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "figures/lab03/teaching"
OUT.mkdir(parents=True, exist_ok=True)
plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 11, "svg.fonttype": "none"})


def assembly_diagram():
    seq = "ACGTTAGCCGATTCGA"
    out = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 980 580" role="img" aria-labelledby="title desc">',
           '<title id="title">Dalle reads a un contig</title>',
           '<desc id="desc">Tre letture di otto basi si sovrappongono per quattro basi e ricostruiscono una sequenza continua di sedici basi.</desc>',
           '<rect width="980" height="580" rx="20" fill="#f5f9fb"/>',
           '<style>text{font-family:Arial,sans-serif;fill:#173248}.base{font-family:monospace;font-size:23px;text-anchor:middle}.label{font-size:23px;font-weight:bold}.note{font-size:17px}</style>']
    def text(x,y,t,cls="note"):
        size = 23 if cls in {"base", "label"} else 17
        family = 'monospace' if cls == 'base' else 'Arial, sans-serif'
        anchor = 'middle' if cls == 'base' else 'start'
        weight = 'bold' if cls == 'label' else 'normal'
        out.append(f'<text x="{x}" y="{y}" class="{cls}" font-size="{size}" font-family="{family}" font-weight="{weight}" text-anchor="{anchor}" fill="#173248">{xml.escape(t)}</text>')
    def read(x,y,letters,color):
        out.append(f'<rect x="{x-19}" y="{y-27}" width="{len(letters)*35}" height="38" rx="6" fill="{color}"/>')
        for i,b in enumerate(letters): text(x+i*35,y,b,"base")
    text(32,43,"Dalle reads a un contig","label")
    text(32,78,"Le sequenze sovrapposte aiutano a ricostruire una regione continua.")
    text(32,132,"1. Reads","label")
    read(280,130,seq[:8],"#bde7e8")
    read(570,170,seq[4:12],"#ffdca4")
    read(310,210,seq[8:],"#d9d3f0")
    text(32,304,"2. Sovrapposizioni","label")
    for i,c in enumerate(["#bde7e8","#ffdca4","#d9d3f0"]): read(280+i*140,280+i*43,seq[i*4:i*4+8],c)
    text(32,462,"3. Contig","label")
    read(280,462,seq,"#a9d8cd")
    text(32,527,"Qui bastano tre frammenti. Nei dati reali, ripetizioni e regioni poco coperte")
    text(32,552,"possono lasciare l'assembly suddiviso in più contig. Schema, non dati del caso.")
    out.append('</svg>')
    (OUT / "reads_contig_semplice.svg").write_text("\n".join(out))


def distances():
    with (ROOT / 'downloads/lab03/case_snp_distances.csv').open() as f:
        rows = list(csv.reader(f))
    labels = rows[0][1:]
    data = np.array([[int(v) for v in r[1:]] for r in rows[1:]])
    fig, axes = plt.subplots(1,2,figsize=(13,5.9),gridspec_kw={"width_ratios":[1.45,1]},layout="constrained")
    for ax, matrix, labs, title in [(axes[0], data, labels, 'Tutti i campioni'),
                                  (axes[1],data[:4,:4],labels[:4],'Dettaglio: quattro campioni vicini')]:
        image=ax.imshow(matrix,cmap='YlGnBu',vmin=0,vmax=int(matrix.max()))
        ax.set_xticks(range(len(labs)),labs,rotation=45,ha='right')
        ax.set_yticks(range(len(labs)),labs)
        ax.set_title(title,pad=14,fontweight='bold',fontsize=12)
        for i in range(len(labs)):
            for j in range(len(labs)):
                ax.text(j,i,str(matrix[i,j]),ha='center',va='center',fontsize=9 if len(labs)>4 else 15,
                        color='white' if matrix[i,j] > matrix.max()*.55 else '#173248')
        fig.colorbar(image,ax=ax,shrink=.72,label='Differenze core-SNP')
    fig.suptitle('Leggere le distanze: i numeri contano più del colore',fontweight='bold',fontsize=16)
    fig.supxlabel('I due pannelli usano scale cromatiche diverse. Nessuna soglia definisce da sola una fonte.',fontsize=11)
    fig.savefig(OUT/'distanze_snp_it.svg',bbox_inches='tight',metadata={'Creator':'Course script; source downloads/lab03/case_snp_distances.csv'})
    plt.close(fig)


class Node:
    def __init__(self, children=None, label=''):
        self.children = children or []
        self.label = label


def parse_tree(text):
    tokens = re.findall(r'[^(),:;\s]+|[(),:;]',text)
    i=0
    def node():
        nonlocal i
        children=[]
        if tokens[i]=='(':
            i+=1
            while True:
                children.append(node())
                if tokens[i]==',': i+=1
                else:
                    assert tokens[i]==')'
                    i+=1
                    break
        label=''
        if i<len(tokens) and tokens[i] not in ',():;':
            label=tokens[i]; i+=1
        if i<len(tokens) and tokens[i]==':': i+=2
        return Node(children,label)
    result=node()
    assert tokens[i]==';'
    return result


def trees():
    fig,axs=plt.subplots(1,2,figsize=(13,6),layout='constrained')
    for ax,filename,title,support in zip(axs,['case_tree_original.nwk','case_tree_filtered.nwk'],
                                       ['Prima del filtro','Dopo il filtro per ricombinazione'],[True,False]):
        root=parse_tree((ROOT/'downloads/lab03'/filename).read_text())
        count=0
        def place(n,depth=0):
            nonlocal count
            n.x=depth
            if not n.children:
                n.y=count; count+=1
            else:
                for child in n.children: place(child,depth+1)
                n.y=np.mean([c.y for c in n.children])
        place(root)
        colors={'P01':'#14655c','P02':'#14655c','F01':'#14655c','E01':'#af6200','REF':'#777'}
        def draw(n):
            if n.children:
                ax.plot([n.x,n.x],[min(c.y for c in n.children),max(c.y for c in n.children)],color='#537282',lw=1.6)
                for c in n.children:
                    ax.plot([n.x,c.x],[c.y,c.y],color='#537282',lw=1.6)
                    draw(c)
                if n.label and support:
                    ax.text(n.x-.05,n.y+.22,str(int(float(n.label))),ha='right',va='bottom',fontsize=9,color='#805520')
            else:
                ax.text(n.x+.12,n.y,n.label,va='center',color=colors.get(n.label,'#173248'),fontweight='bold')
        draw(root)
        ax.set_ylim(-1,count)
        ax.set_xlim(-.65,7.3)
        ax.invert_yaxis()
        ax.axis('off')
        ax.set_title(title,fontweight='bold',fontsize=13)
    fig.suptitle('Confrontare i raggruppamenti dei due alberi',fontsize=17,fontweight='bold')
    fig.supxlabel('Disegno topologico: le lunghezze dei rami NON rappresentano distanze.\nNumeri a sinistra = supporti dell’albero originale; REF = riferimento analitico, non un campione.',fontsize=11)
    fig.savefig(OUT/'alberi_confronto_it.svg',bbox_inches='tight')
    plt.close(fig)


if __name__=='__main__':
    assembly_diagram()
    distances()
    trees()
    print('Wrote 3 LAB03 teaching figures.')
