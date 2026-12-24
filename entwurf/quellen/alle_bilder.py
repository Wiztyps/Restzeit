"""Bildet alle Tafeln ab, nach Zeilen geordnet: python3 -I alle_bilder.py <Zielordner> [Vergrößerung]
Vorher `node build2.mjs` ausführen. Braucht Playwright, Pillow und Google Chrome."""
import json, os, re, sys
from playwright.sync_api import sync_playwright
D = '/home/claude/design/'
ziel, scale = sys.argv[1], float(sys.argv[2]) if len(sys.argv) > 2 else 2
c = json.load(open(D + 'project2/canvas.json'))
zeilen = sorted(((n['y'] + 250, n['text']) for n in c['notes'].values()))
kurz = lambda s: re.sub(r'[^a-z0-9]+', '-', s.lower().replace('ä', 'ae').replace('ö', 'oe').replace('ü', 'ue').replace('ß', 'ss')).strip('-')
liste = []
with sync_playwright() as p:
    b = p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox', '--allow-file-access-from-files', '--disable-background-networking', '--disable-component-update', '--disable-sync', '--no-first-run', '--disable-default-apps'])
    pg = b.new_page(viewport={'width': 390, 'height': 844}, device_scale_factor=scale)
    for i, (y, text) in enumerate(zeilen, 1):
        ordner = f"{i:02d}-{'-'.join(kurz(text).split('-')[:4])}"
        os.makedirs(f'{ziel}/{ordner}', exist_ok=True); liste.append(f'\n**{ordner}** - {text}\n')
        tafeln = sorted((v['x'], k, v['title']) for k, v in c['boards'].items() if v['y'] == y)
        for j, (_, k, titel) in enumerate(tafeln, 1):
            name = k.replace('.dc.html', '')
            if c['boards'][k].get('is_interactive'):  # Platzhalter füllen sich erst im Entwurf
                liste.append(f'- `{name}`: {titel} (bedienbar, deshalb nur im Entwurf)'); continue
            pg.goto(f'file://{D}shots/{name}.html'); pg.wait_for_timeout(150)
            datei = f'{j:02d}-{name}.png'; pg.screenshot(path=f'{ziel}/{ordner}/{datei}'); liste.append(f'- `{datei}`: {titel}')
    b.close()
open(f'{ziel}/LIESMICH.md', 'w').write('# Bilder aller Tafeln\n\nJede Zeile des Entwurfs ist ein Ordner.\n' + '\n'.join(liste) + '\n')
print(sum(x.startswith('- ') and '.png' in x for x in liste), 'Bilder')
