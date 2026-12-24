"""Kontaktbogen: python3 -I store_reihe.py AUS.png BREITE_JE_BILD SPALTEN bild.png ..."""
import sys
from PIL import Image
aus, b, sp = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); fs = sys.argv[4:]
ims = [Image.open(f).convert('RGB') for f in fs]; ims = [i.resize((b, round(i.height * b / i.width)), Image.LANCZOS) for i in ims]
h = max(i.height for i in ims); z = -(-len(ims) // sp); W = Image.new('RGB', (sp * (b + 18) + 18, z * (h + 18) + 18), (255, 255, 255))
for k, i in enumerate(ims): W.paste(i, (18 + (k % sp) * (b + 18), 18 + (k // sp) * (h + 18)))
W.save(aus); print(W.size)
