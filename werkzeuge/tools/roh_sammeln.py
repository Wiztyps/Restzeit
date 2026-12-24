"""Sammelt Aufnahmen in einem Ordner, ohne Transparenz: python3 -I roh_sammeln.py ZIEL QUELLE [QUELLE ...]
Quellen sind Ordner mit PNG-Dateien, spätere überschreiben frühere. probe.png und spur-*.png bleiben draußen."""
import os, sys
from PIL import Image
ziel = sys.argv[1]; os.makedirs(ziel, exist_ok=True)
for quelle in sys.argv[2:]:
    for name in sorted(os.listdir(quelle)):
        if not name.endswith('.png') or name == 'probe.png' or name.startswith('spur-'): continue
        bild = Image.open(os.path.join(quelle, name)).convert('RGB')
        assert bild.size == (1206, 2622), (name, bild.size)
        bild.save(os.path.join(ziel, name), compress_level=9)
print(ziel, len(os.listdir(ziel)), 'Aufnahmen')
