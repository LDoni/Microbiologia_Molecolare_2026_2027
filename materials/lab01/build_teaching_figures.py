from pathlib import Path
from html import escape

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "figures/lab01"
OUT.mkdir(parents=True, exist_ok=True)

def text(x, y, s, size=22, color="#1e293b", weight="normal", anchor="start", mono=False):
    family = "monospace" if mono else "Arial, sans-serif"
    return f'<text x="{x}" y="{y}" text-anchor="{anchor}" font-family="{family}" font-size="{size}" fill="{color}" font-weight="{weight}">{escape(s)}</text>'

def rect(x,y,w,h,fill="#f0f7f9",stroke="#9bbac6",rx=12):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" fill="{fill}" stroke="{stroke}" stroke-width="2"/>'

def line(x1,y1,x2,y2,color="#64748b",dash=False,marker=False):
    return f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{color}" stroke-width="3"'+(' stroke-dasharray="7 6"' if dash else '')+(' marker-end="url(#arrow)"' if marker else '')+'/>'

def save(name,w,h,title,desc,parts):
    svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}" role="img" aria-labelledby="title desc">\n'
    svg+=f'<title id="title">{escape(title)}</title><desc id="desc">{escape(desc)}</desc>\n'
    svg+='<defs><marker id="arrow" markerWidth="8" markerHeight="8" refX="6" refY="3" orient="auto" markerUnits="strokeWidth"><path d="M0,0 L0,6 L6,3 z" fill="#64748b"/></marker></defs>\n'
    svg+=rect(1,1,w-2,h-2,fill="#ffffff",stroke="#dce6ed",rx=16)
    svg+='\n'.join(parts)+'\n</svg>\n'
    (OUT/name).write_text(svg)

p=[text(35,45,"Dove ti trovi cambia il significato di un percorso",25,weight="bold")]
p+=[rect(340,76,420,70,fill="#063970",stroke="#063970"),text(550,120,"cartella del corso",25,color="white",weight="bold",anchor="middle")]
p+=[line(550,146,550,182),line(147,182,952,182)]
for x,name,desc in [(35,"raw_fastqc/","dati in ingresso"),(300,"materials/","schede e dati"),(565,"tools/","comandi del corso"),(830,"results/","il tuo lavoro")]:
    p+=[line(x+112,182,x+112,221),rect(x,224,225,96),text(x+112,262,name,23,anchor="middle",mono=True),text(x+112,294,desc,19,anchor="middle")]
p+=[rect(35,361,1020,91,fill="#eef7f4",stroke="#b8d5ca")]
p+=[text(58,392,"Se sei in raw_fastqc/:  ..  risale al corso",23,weight="bold"),text(58,426,"../materials  raggiunge le schede senza partire da /",23,mono=True)]
save("lab01_percorsi.svg",1090,480,"Cartelle del corso e percorsi relativi","Cartella del corso con quattro directory. Da raw_fastqc, due punti risalgono al corso e ../materials raggiunge materials.",p)

p=[text(35,45,"Un record FASTQ: quattro righe per ogni read",25,weight="bold")]
rows=[
 ("@read_001/1","Identificativo della read","#e9f2fb"),
 ("ACGTTGCAACGT","Sequenza: 12 basi nell'esempio","#e8f5f0"),
 ("+","Separatore","#f5f0fb"),
 ("IIIIIIIIIIII","Qualità: un carattere per ogni base","#fff4df")
]
for i,(seq,label,color) in enumerate(rows):
    y=75+i*72
    p+=[rect(35,y,475,58,fill=color,stroke="#dce6ed"),text(60,y+38,seq,27,mono=True),text(543,y+37,label,23)]
p+=[text(35,391,"Il file .gz comprime questi record; gzip -dc ne legge il testo.",22)]
save("lab01_fastq_record.svg",1090,425,"Come leggere un record FASTQ","Quattro righe: identificativo, sequenza, più e qualità. Nell'esempio la sequenza e la qualità sono lunghe 12 caratteri.",p)

p=[text(35,45,"Qualità e lunghezza vanno considerate insieme",25,weight="bold")]
p+=[text(35,82,"Esempio: regione da ricostruire di 400 bp, dopo i primer",22)]
# scale 2px per bp; coordinate 170..970, common region shaded
p+=[text(35,130,"Regione",21),line(170,123,970,123)]
p+=[text(170,151,"0",18,anchor="middle"),text(970,151,"400 bp",18,anchor="middle")]
p+=[text(35,200,"Caso A",23,weight="bold")]
p+=[rect(570,166,100,124,fill="#e1f3eb",stroke="#e1f3eb",rx=0)]
p+=[line(170,187,670,187,color="#087e8b"),text(182,180,"R1: 250 bp",20),line(570,244,970,244,color="#b86b16"),text(740,236,"R2: 200 bp",20)]
p+=[text(620,279,"50 bp in comune",19,anchor="middle",weight="bold"),text(170,320,"250 + 200 − 400 = 50 bp di sovrapposizione",22)]
p+=[text(35,371,"Caso B",23,weight="bold")]
p+=[rect(610,339,20,105,fill="#fbe8e6",stroke="#fbe8e6",rx=0)]
p+=[line(170,358,610,358,color="#087e8b"),text(182,351,"R1: 220 bp",20),line(630,415,970,415,color="#b86b16"),text(740,407,"R2: 170 bp",20)]
p+=[text(170,480,"220 + 170 − 400 = −10: manca un tratto di 10 bp",22)]
p+=[text(35,526,"Una sovrapposizione è necessaria; deve anche essere coerente nella sequenza.",21)]
save("lab01_overlap.svg",1090,555,"Sovrapposizione dei mate e taglio delle reads","Regione di 400 basi. Due reads di 250 e 200 basi si sovrappongono per 50; due reads di 220 e 170 lasciano 10 basi non coperte.",p)
print("Created 3 original teaching diagrams.")
