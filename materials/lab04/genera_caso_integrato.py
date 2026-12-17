#!/usr/bin/env python3
"""Draw original teaching schematics from the explicit fictional case CSVs.

No biological sequence analysis, experimental measurement or external image
is used. The output remains editable SVG, with labels and textual alternatives.
"""
from pathlib import Path
import csv
import hashlib
import html
import json

ROOT = Path(__file__).resolve().parents[2]
DATA = ROOT / "materials/lab04/caso"
OUT = ROOT / "figures/lab04"
INK = "#193b49"
MUTED = "#48636e"
TEAL = "#177c84"
LIME = "#d8e1c4"
GOLD = "#a66c1c"
ROSE = "#a04d67"


def text(x, y, value, size=22, color=INK, anchor="start", weight="400"):
    return (f'<text x="{x}" y="{y}" font-family="DejaVu Sans, Arial, sans-serif" '
            f'font-size="{size}" fill="{color}" text-anchor="{anchor}" '
            f'font-weight="{weight}">{html.escape(str(value))}</text>')


def rect(x, y, w, h, fill, stroke="none", radius=14, extra=""):
    return (f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{radius}" '
            f'fill="{fill}" stroke="{stroke}" stroke-width="2" {extra}/>')


def document(title, desc, width, height, body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" '
            f'viewBox="0 0 {width} {height}" role="img" aria-labelledby="title desc">'
            f'<title id="title">{html.escape(title)}</title><desc id="desc">{html.escape(desc)}</desc>'
            + rect(0, 0, width, height, "#ffffff", radius=0)
            + "".join(body) + "</svg>\n")


POSITIONS = [(-52, -56), (-6, -70), (51, -50), (-63, -10), (-13, -20),
             (43, -4), (-42, 45), (12, 44), (58, 48), (-12, 80), (73, 13), (22, -40)]


def plate(cx, cy, label, plaques, case_id):
    parts = [f'<g data-case="{html.escape(case_id)}" data-plaques="{plaques}">',
             text(cx, cy-133, label, 25, anchor="middle", weight="700"),
             f'<circle cx="{cx}" cy="{cy}" r="110" fill="#eff2eb" stroke="#81977c" stroke-width="3"/>',
             f'<circle cx="{cx}" cy="{cy}" r="101" fill="{LIME}" stroke="#b0bda0"/>']
    for x, y in POSITIONS[:plaques]:
        parts.append(f'<circle class="plaque" cx="{cx+x}" cy="{cy+y}" r="9" fill="#ffffff" stroke="#b8c5a5" stroke-width="1.5"/>')
    parts.append('</g>')
    return "".join(parts)


def csv_rows(name):
    with (DATA/name).open(encoding="utf-8", newline="") as handle:
        return list(csv.DictReader(handle))


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    outputs = {}
    plaques = csv_rows("placche_B01.csv")
    body = [text(45, 50, "Il primo pannello: isolato B01", 30, weight="700"),
            text(45, 85, "Stesso isolato batterico, preparati fagici diversi", 19, MUTED)]
    centers = [(265, 260), (735, 260), (265, 585), (735, 585)]
    for item, (cx, cy) in zip(plaques, centers):
        body.append(plate(cx, cy, f"B01 + {item['fago']}", int(item["placche_B01"]), item['fago']))
    body.append(plate(*centers[3], "B01 senza fago", 0, "controllo"))
    body += [text(500, 741, "Zone chiare = placche     ·     Fondo colorato = tappeto batterico", 18, MUTED, "middle")]
    outputs["caso_placche_B01.svg"] = document("Le piastre con B01", "Schema del fascicolo: Fago A 12 placche, Fago B 9, Fago C zero; controllo senza fago zero.", 1000, 780, body)

    results = csv_rows("risposte_ospiti.csv")
    body = [text(45, 50, "Il secondo pannello: Fago B", 30, weight="700"),
            text(45, 85, "Stesso fago, quattro isolati della stessa specie", 19, MUTED)]
    for item, (cx, cy) in zip(results, centers):
        # Nine symbols mean a positive panel; only presence/absence is encoded
        # in the CSV. These are not four quantitative plaque counts.
        n = 9 if int(item['Fago B']) else 0
        body.append(plate(cx, cy, f"Fago B su {item['isolato']}", n, item['isolato']))
    body.append(text(500, 741, "Registriamo presenza o assenza di placche per ciascuna coppia", 18, MUTED, "middle"))
    outputs["caso_PB_ospiti.svg"] = document("Fago B su quattro isolati", "Schema del fascicolo: placche osservate su B01 e B04; nessuna osservata su B02 e B03. I simboli rappresentano esiti qualitativi.", 1000, 780, body)

    genome = csv_rows("referto_genomi.csv")
    body = [text(40, 50, "Che cosa segnala il referto genomico?", 29, weight="700"),
            text(40, 85, "Funzioni raggruppate; nessuna scala di lunghezza o coordinata", 19, MUTED)]
    labels = [("Struttura", "#e0edf0", TEAL), ("Replicazione", "#e6e9f4", "#576899"),
              ("Lisi", "#f6ead6", GOLD), ("Lisogenia", "#f2e3e9", ROSE)]
    for row_i, item in enumerate(genome):
        y = 132+135*row_i
        body.append(rect(30, y, 1040, 105, "#f7f9fa"))
        body.append(text(65, y+62, item['fago'], 28, weight="700"))
        for column, (label, fill, color) in enumerate(labels):
            x = 170+220*column
            detected = column != 3 or item['modulo_lisogenia'] == 'rilevato'
            body.append(rect(x, y+20, 200, 66, fill if detected else "#ffffff",
                             color if detected else "#c2cbd0", extra='' if detected else 'stroke-dasharray="5 5"'))
            body.append(text(x+100, y+60, label if detected else "Non rilevato", 21,
                             color if detected else MUTED, "middle", "600"))
    body.append(text(40, 578, "La differenza da discutere è nel referto di Fago A.", 20, MUTED))
    outputs["caso_genomi.svg"] = document("Confronto delle funzioni annotate", "Schemi funzionali didattici. Fago A include un modulo di lisogenia, non rilevato nei referti di Fago B e Fago C. Non sono mappe di sequenze reali.", 1100, 620, body)

    body = [text(40, 48, "Dove può cambiare l'esito dell'infezione?", 28, weight="700"),
            text(40, 82, "La coppia fago-batterio conta sia all'esterno sia all'interno della cellula", 18, MUTED),
            rect(270, 150, 735, 402, "#eef5f2", "#74a494", 110),
            text(640, 196, "CELLULA BATTERICA", 20, TEAL, "middle", "700"),
            '<polygon points="90,235 115,220 140,235 140,265 115,280 90,265" fill="#dce7f1" stroke="#547594" stroke-width="3"/>',
            '<path d="M140 250 L200 250 M180 250 L203 230 M180 250 L203 270" fill="none" stroke="#547594" stroke-width="4"/>',
            text(116, 315, "Fago", 22, INK, "middle"),
            '<path d="M247 228 L267 228 L267 272 L247 272" fill="none" stroke="#177c84" stroke-width="7"/>',
            rect(30, 375, 260, 145, "#f6f7fa", "#d0d9df"),
            text(52, 410, "1. Superficie", 22, weight="700"),
            text(52, 446, "Recettori e", 19, MUTED),
            text(52, 474, "riconoscimento", 19, MUTED),
            rect(350, 240, 570, 97, "#ffffff", "#d0ded8"),
            text(378, 273, "2. DNA nella cellula", 22, weight="700"),
            text(378, 307, "Può essere riconosciuto da sistemi di difesa", 18, MUTED),
            rect(350, 369, 266, 134, "#fff8e9", "#d5bb82"),
            text(483, 405, "Restrizione-", 21, GOLD, "middle", "700"),
            text(483, 433, "modificazione", 21, GOLD, "middle", "700"),
            text(483, 475, "Riconoscimento del DNA", 17, MUTED, "middle"),
            rect(642, 369, 278, 134, "#e9edf8", "#a7b3d5"),
            text(781, 418, "CRISPR-Cas", 23, "#576899", "middle", "700"),
            text(781, 457, "Memoria di sequenze", 18, MUTED, "middle"),
            text(781, 482, "e riconoscimento del bersaglio", 16, MUTED, "middle"),
            text(520, 601, "Un sistema rilevato nel genoma non predice da solo l'esito con ogni fago.", 19, MUTED, "middle")]
    outputs["caso_difese.svg"] = document("Superficie e difese intracellulari", "Schema concettuale non specifico dei campioni: il contatto con recettori è distinto dal riconoscimento intracellulare del DNA, illustrato con restrizione-modificazione e CRISPR-Cas.", 1040, 640, body)

    manifest = {"kind": "original_teaching_schematics", "case_provenance": "materials/lab04/caso/PROVENIENZA.md", "files": []}
    for name, content in outputs.items():
        path = OUT/name
        path.write_text(content, encoding="utf-8")
        manifest['files'].append({"path": str(path.relative_to(ROOT)), "sha256": hashlib.sha256(path.read_bytes()).hexdigest()})
    (DATA/'figure_manifest.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False)+'\n', encoding="utf-8")
    print(f"Created {len(outputs)} original schematic figures from the teaching case.")


if __name__ == '__main__':
    main()
