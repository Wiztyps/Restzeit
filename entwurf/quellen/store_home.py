"""Home-Bildschirm mit Widgets: python3 -I store_home.py VORLAGE.png WIDGETS.png ZIEL.png

VORLAGE ist eine echte Aufnahme des Home-Bildschirms (Hintergrundbild, Ränder und Glanz der Widgets kommen daher),
WIDGETS die Seite „widgets“ aus dem Bildermodus: dieselben Widgets, von der App selbst gezeichnet, an derselben Stelle.
Uhrzeit und Symbole oben kommen ebenfalls aus der zweiten Aufnahme.
"""
import sys
import cv2
import numpy as np

vorlage, widgets, ziel = sys.argv[1:4]
a = cv2.imread(vorlage).astype(np.float32); w = cv2.imread(widgets).astype(np.float32)
assert a.shape == w.shape == (2622, 1206, 3), (a.shape, w.shape)
L, R = 79, 1127                       # linker und rechter Rand beider Widgets
O1, U1, O2, U2 = 269, 763, 873, 1966  # oben und unten

# 1. Alte Statusleiste entfernen, dann neue einsetzen (schwarz auf weiß aufgenommen, hier weiß)
leiste = a[:190].astype(np.uint8)
hell = cv2.cvtColor(leiste, cv2.COLOR_BGR2GRAY).astype(np.float32)
grund = cv2.morphologyEx(hell, cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_RECT, (75, 75)))
maske = ((hell - grund) > 14).astype(np.uint8) * 255
maske[:, :150] = 0; maske[:, 340:800] = 0; maske[:, 1110:] = 0; maske[:55] = 0; maske[140:] = 0
maske = cv2.dilate(maske, np.ones((13, 13), np.uint8))
a[:190] = cv2.inpaint(leiste, maske, 9, cv2.INPAINT_TELEA)
deck = 1 - w[:190].mean(2, keepdims=True) / 255
insel = np.zeros((190, 1206, 1), np.float32); insel[:, 400:806] = 1      # die Insel zeichnet der Rahmen
deck = deck * (1 - insel)
a[:190] = a[:190] * (1 - deck) + 255 * deck

# 2. Farbiges Widget: Verlauf aus der echten Aufnahme, Inhalt aus der neuen
flach = np.median(w[O1 + 4:O1 + 40, L + 200:R - 200].reshape(-1, 3), 0)
innen = slice(O1 + 40, U1 - 40), slice(L + 44, R - 44)
verlauf = np.median(a[O1 + 40:U1 - 40, L + 14:L + 44], 1, keepdims=True)
verlauf = cv2.GaussianBlur(np.repeat(verlauf, 3, 1), (1, 31), 0)[:, :1]
a[innen] = np.clip(verlauf + (w[innen] - flach) * (255 - verlauf) / (255 - flach), 0, 255)

# 3. Weißes Widget: Inhalt übernehmen, Rand und Glanz bleiben
innen = slice(O2 + 50, U2 - 50), slice(L + 40, R - 40)
a[innen] = w[innen]

# 4. Suchen-Feld unten entfernen: Sein oberer Rand wäre am Bildrand noch zu sehen, und zwar auf Deutsch.
#    Die letzte freie Zeile darüber läuft schräg weiter, in der Richtung der hellen Kante im Hintergrundbild.
oben = 2104; zeile = a[oben - 1].copy()
for y in range(oben, 2200):
    x = np.clip(np.arange(455, 752) + 0.746 * (y - oben), 0, 1205)
    neu = np.stack([np.interp(x, np.arange(1206), zeile[:, k]) for k in range(3)], 1)
    deck = np.clip(np.minimum(np.arange(297), np.arange(297)[::-1]) / 14, 0, 1)[:, None]
    a[y, 455:752] = a[y, 455:752] * (1 - deck) + neu * deck
cv2.imwrite(ziel, np.clip(a + 0.5, 0, 255).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 6])
print(ziel, 'Grundfarbe', flach[::-1])
