#!/usr/bin/env python3
"""Figure della lezione italiana ricavate esclusivamente dalle tabelle locali.
Eseguire dalla radice del corso. Non modifica i dati e non ricalcola le analisi.
"""
from pathlib import Path
import pandas as pd
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
import numpy as np

root = Path(__file__).resolve().parents[2]
data = root / 'data-curation/lab02'
out = root / 'figures/lab02'
out.mkdir(parents=True, exist_ok=True)
plt.rcParams.update({'font.family': 'DejaVu Sans', 'font.size': 11,
                     'svg.fonttype': 'none', 'axes.spines.top': False,
                     'axes.spines.right': False, 'axes.titleweight': 'bold',
                     'figure.facecolor': 'white', 'axes.facecolor': 'white'})
colors = {'ANW': '#2864b8', 'ANC': '#bd6b16', 'ANE': '#178476'}
meta = pd.read_csv(data / 'sample_metadata.csv')
ids = meta.loc[meta.Zone.notna()].sort_values('NavigationDay').sample_id.tolist()

def save(fig, name):
    fig.savefig(out / (name + '.svg'), bbox_inches='tight')
    fig.savefig(out / (name + '.png'), bbox_inches='tight', dpi=150)
    plt.close(fig)

depth = pd.read_csv(data / 'sequencing_depth.csv').set_index('sample_id')
order = ids + ['sa16', 'sa17']
fig, ax = plt.subplots(figsize=(11, 5))
y = depth.loc[order, 'reads']
ax.bar(order, y, color=[colors.get(z, '#717784') for z in depth.loc[order, 'Zone']])
for i in [15, 16]:
    ax.annotate(f'{y.iloc[i]:,}'.replace(',', '.'), (i, y.iloc[i]),
                xytext=(0, 7), textcoords='offset points', ha='center', fontsize=10)
ax.set(ylabel='Reads nella tabella di conteggi', xlabel='Campioni ambientali in ordine di navigazione; controlli a destra',
       title='Quante letture contribuiscono a ogni campione?')
ax.set_ylim(0, y.max() * 1.15)
ax.tick_params(axis='x', labelrotation=45)
ax.axvline(14.5, color='#c8cbd0', linewidth=1)
ax.text(.98, .93, 'sa16: negativo\nsa17: positivo', transform=ax.transAxes, ha='right', va='top')
ax.grid(axis='y', alpha=.18)
ax.set_axisbelow(True)
save(fig, 'lab02_profondita_it')

alpha = pd.read_csv(data / 'alpha_diversity.csv').set_index('sample_id').loc[ids]
fig, axes = plt.subplots(1, 2, figsize=(12, 4.8), layout='constrained')
for ax, metric, ylabel in zip(axes, ['Observed', 'Shannon'], ['ASV osservate', 'Indice di Shannon']):
    ax.scatter(range(len(alpha)), alpha[metric], color=[colors[z] for z in alpha.Zone], s=48, zorder=3)
    ax.set_xticks(range(len(alpha)), alpha.index, rotation=60)
    ax.set(ylabel=ylabel, xlabel='Campioni in ordine di navigazione')
    ax.grid(axis='y', alpha=.18)
    for key in ['sa4', 'sa6']:
        i = ids.index(key)
        ax.scatter(i, alpha.loc[key, metric], s=150, facecolors='none', edgecolors='#172e42', linewidths=1.3)
        val = f'{alpha.loc[key, metric]:.3f}' if metric == 'Shannon' else str(alpha.loc[key, metric])
        ax.annotate(val, (i, alpha.loc[key, metric]), xytext=(0, -23 if key == 'sa6' else 12),
                    textcoords='offset points', ha='center', fontsize=9)
axes[0].set_title('Quante varianti osservo?')
axes[1].set_title('Come sono distribuite le letture?')
save(fig, 'lab02_diversita_it')

comp = pd.read_csv(data / 'genus_composition_top12.csv')
taxa = [x for x in comp.genus_plot.unique() if x != 'Other'] + ['Other']
mat = comp.pivot(index='Sample', columns='genus_plot', values='relative_abundance').fillna(0).loc[ids, taxa]
assert np.allclose(mat.sum(axis=1), 1)
fig, ax = plt.subplots(figsize=(12, 6))
bottom = np.zeros(len(mat))
palette = list(plt.get_cmap('tab20').colors)
for i, taxon in enumerate(taxa):
    values = mat[taxon].to_numpy() * 100
    ax.bar(range(len(mat)), values, bottom=bottom, color='#d7dbe0' if taxon == 'Other' else palette[i],
           width=.84, label='Altri / non assegnati al genere' if taxon == 'Other' else taxon)
    bottom += values
ax.set_xticks(range(len(mat)), ids, rotation=45)
ax.set(ylabel='Abbondanza relativa delle letture (%)', ylim=(0, 104),
       title='La stessa diversità può accompagnarsi a composizioni diverse')
for zone in ['ANW', 'ANC', 'ANE']:
    group_ids = meta.loc[meta.Zone == zone, 'sample_id']
    positions = [ids.index(k) for k in group_ids]
    ax.annotate(zone, (np.mean(positions), 102), ha='center', va='bottom', color=colors[zone], weight='bold')
for cut in [5.5, 10.5]: ax.axvline(cut, color='white', linewidth=4)
ax.legend(loc='upper center', bbox_to_anchor=(.5, -.17), ncol=4, frameon=False, fontsize=9)
fig.subplots_adjust(bottom=.29)
save(fig, 'lab02_composizione_it')

pc = pd.read_csv(data / 'pcoa_bray_coordinates.csv').set_index('sample_id')
fig, ax = plt.subplots(figsize=(10.5, 6.4))
for zone in ['ANW', 'ANC', 'ANE']:
    points = pc.loc[pc.Zone == zone]
    ax.scatter(points.PCoA1, points.PCoA2, color=colors[zone], label=zone, s=58, zorder=3)
offsets = {'sa1':(7,7), 'sa2':(5,-16), 'sa3':(-42,-12), 'sa4':(8,-6),
           'sa5':(12,4), 'sa6':(-5,25), 'sa7':(-38,-13), 'sa8':(6,-15),
           'sa9':(5,8), 'sa10':(5,8), 'sa11':(5,8), 'sa12':(-25,-15),
           'sa13':(4,-17), 'sa14':(-37,5), 'sa15':(8,9)}
for key, row in pc.iterrows():
    ax.annotate(key, (row.PCoA1, row.PCoA2), xytext=offsets.get(key, (5,5)),
                textcoords='offset points', fontsize=10,
                arrowprops=dict(arrowstyle='-', color='#8c929a', linewidth=.6),
                bbox=dict(boxstyle='round,pad=.12', fc='white', ec='none', alpha=.9))
ax.set(xlabel='PCoA 1', ylabel='PCoA 2', title='Composizione delle comunità: Bray-Curtis e PCoA')
ax.legend(title='Zona', frameon=False, loc='upper left')
ax.set_aspect('equal', adjustable='box')
ax.grid(alpha=.18)
ax.margins(.13)
save(fig, 'lab02_pcoa_it')
