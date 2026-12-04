#!/usr/bin/env python3
"""Build a local content-review preview with Pandoc, without running Quarto.

This is not the GitHub Pages build. It deliberately avoids copying classroom
datasets and uses no CDN. Use `quarto render` for the published site.
"""
from pathlib import Path
import argparse
import html
import re
import shutil
import subprocess

ROOT = Path(__file__).resolve().parents[1]
PAGES = ["index", "programma", "lab-01-fastq-asv", "lab-02-atlantic-microbiome",
         "lab-03-interactive-investigation", "lab-04-virtual-experiment",
         "bash", "ampwrap", "intro-r", "biostatistica"]
NAV = [("index", "Corso"), (PAGES[2], "1 · Linux"), (PAGES[3], "2 · R e SEA4BLUE"),
       (PAGES[4], "3 · Genomi"), (PAGES[5], "4 · Fagi e CRISPR"), ("programma", "Avvio")]


def build(destination):
    if not shutil.which("pandoc"):
        raise SystemExit("Pandoc non è disponibile. Per la versione pubblicabile usa quarto render.")
    destination.mkdir(parents=True, exist_ok=True)
    for name in ["styles.css", "lab-components.js"]:
        shutil.copy2(ROOT/name, destination/name)
    navigation = "".join(f'<a href="{page}.html">{html.escape(label)}</a>' for page,label in NAV)
    copied = set()
    for page in PAGES:
        source = ROOT/(page+".qmd")
        process = subprocess.run(["pandoc", str(source), "--from=markdown", "--to=html5", "--section-divs"],
                                 text=True, capture_output=True, check=True)
        if process.stderr.strip():
            print(f"Pandoc {page}: {process.stderr.strip()}")
        body = process.stdout
        body = re.sub(r'(href=["\'])([^"\']+)\.qmd(?=[#"\'])',r'\1\2.html',body)
        for asset in re.findall(r'(?:src|href)=["\']([^"\']+)["\']',body):
            clean=asset.split('#')[0].split('?')[0]
            if not clean or re.match(r'^[a-zA-Z]+:',clean) or clean.endswith('.html'):
                continue
            local = (ROOT/clean).resolve()
            if not local.is_relative_to(ROOT) or not local.is_file():
                continue
            # Only presentation assets belong in the static review artifact.
            if local.suffix.lower() not in {'.svg','.png','.jpg','.jpeg','.webp','.gif'}:
                continue
            target=destination/clean
            target.parent.mkdir(parents=True,exist_ok=True)
            shutil.copy2(local,target)
            copied.add(clean)
        first=re.search(r'<h1[^>]*>(.*?)</h1>',body,re.S)
        title=re.sub('<[^>]+>','',first.group(1)) if first else page
        shell=f'''<!doctype html>
<html lang="it" class="lang-it"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="generator" content="Pandoc content review, not Quarto publication">
<title>{html.escape(title)} · Microbiologia Molecolare</title>
<link rel="stylesheet" href="styles.css">
<style>
*{{box-sizing:border-box}}body{{margin:0;font:17px/1.65 system-ui,-apple-system,Segoe UI,sans-serif;background:#fff}}a{{color:#086a86}}pre{{white-space:pre}}code{{font-family:ui-monospace,monospace;font-size:.9em}}main.content{{display:block;padding-block:2rem}}header.preview-header{{background:#063c5d;color:white;padding:.8rem 1rem}}header nav{{max-width:68rem;margin:auto;display:flex;flex-wrap:wrap;gap:.5rem 1.2rem}}header a{{color:white;text-decoration:none;font-weight:600}}.preview-note{{max-width:68rem;margin:.5rem auto 0;padding:0 1rem;font-size:.75rem;color:#596e78}}table{{border-collapse:collapse}}figure{{margin-inline:0}}.callout-note{{background:#f1f8fb;border-left:4px solid #087e8b;padding:.8rem 1rem;margin:1.2rem 0}}.hero a{{display:inline-block;margin-top:1rem;text-decoration:none}}.preview-footer{{margin:2rem auto;padding:1rem;border-top:1px solid #d5e0e5;max-width:68rem;font-size:.85rem}}kbd{{border:1px solid #c8d6dd;border-radius:3px;padding:.1rem .25rem;background:#f5f8fa}}.sourceCode span.kw,.sourceCode span.fu{{color:#155a89}}.sourceCode span.st{{color:#865115}}.sourceCode span.co{{color:#637b69}}
</style></head><body>
<header class="preview-header"><nav aria-label="Lezioni">{navigation}</nav></header>
<p class="preview-note">Anteprima del contenuto con Pandoc. La pubblicazione del corso viene generata con Quarto.</p>
<main class="content" id="quarto-document-content">{body}</main>
<footer class="preview-footer">Microbiologia Molecolare · 2026/2027</footer>
<script src="lab-components.js" defer></script></body></html>'''
        (destination/(page+'.html')).write_text(shell)
    (destination/'README.txt').write_text('Anteprima di revisione generata con Pandoc. Aprire index.html nel browser.\nNon contiene dataset né risultati riservati; non sostituisce quarto render.\n')
    print(f"Preview: {len(PAGES)} pages, {len(copied)} local images, {destination}")


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output',type=Path,default=ROOT/'review-preview')
    args=parser.parse_args()
    build(args.output.resolve())
