"""Bildet HTML-Seiten in fester Größe ab, ohne Transparenz: python3 -I store_bild.py BREITE HOEHE ZIEL seite.html ..."""
import os, sys
from playwright.sync_api import sync_playwright
from PIL import Image
w, h, ziel = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3]
os.makedirs(ziel, exist_ok=True)
with sync_playwright() as p:
    b = p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox', '--allow-file-access-from-files', '--disable-background-networking', '--disable-component-update', '--disable-sync', '--no-first-run', '--disable-default-apps', '--force-color-profile=srgb'])
    pg = b.new_page(viewport={'width': w, 'height': h}, device_scale_factor=1)
    for s in sys.argv[4:]:
        pg.goto('file://' + os.path.abspath(s)); pg.evaluate('document.fonts.ready'); pg.wait_for_timeout(120)
        aus = os.path.join(ziel, os.path.basename(s).replace('.html', '.png'))
        pg.screenshot(path=aus)
        bild = Image.open(aus).convert('RGB'); assert bild.size == (w, h), bild.size
        bild.save(aus, compress_level=9)
    b.close()
