"""Macht aus den Simulator-Aufnahmen fertige Store-Bilder.

Aufruf: python3 -I store_bilder.py ZIEL QUELLE=NAME [QUELLE=NAME ...]
Größe bleibt 1206 x 2622 (iPhone mit Dynamic Island, mittleres Display).
Entfernt den Alphakanal und den schwarzen 3x3-Punkt oben links, den der
Simulator in jede Aufnahme schreibt. Sonst wird nichts verändert.
"""
import sys, os
from PIL import Image

ziel = sys.argv[1]
os.makedirs(ziel, exist_ok=True)
for paar in sys.argv[2:]:
    quelle, name = paar.rsplit('=', 1)
    bild = Image.open(quelle)
    assert bild.size == (1206, 2622), (quelle, bild.size)
    if 'A' in bild.getbands():
        assert bild.getchannel('A').getextrema() == (255, 255), 'echte Transparenz in ' + quelle
    bild = bild.convert('RGB')
    # 6x6 Pixel oben links durch den Streifen direkt daneben ersetzen
    bild.paste(bild.crop((6, 0, 12, 6)), (0, 0))
    pfad = os.path.join(ziel, name + '.png')
    bild.save(pfad, compress_level=9)
    print(f'{pfad}  {bild.size[0]}x{bild.size[1]} {bild.mode}  {os.path.getsize(pfad)//1024} KB')
