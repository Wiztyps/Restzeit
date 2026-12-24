// Übersicht einer Sprache zum Ansehen: Kopfzeile, Suchbild und zehn Bildschirmfotos auf einem Blatt.
// Aufruf: node store_uebersicht.mjs <Ordner mit fertigen Bildern> <Ziel.html> de|en
import { writeFileSync } from 'node:fs';
import { BILDER, CSS } from './store.mjs';
const [von, ziel, sp] = process.argv.slice(2);
const T = { de: ['Taskpilot im App Store', 'Deutsch', 'Kopfzeile der Produktseite', 'Bild in den Suchergebnissen', 'Bildschirmfotos, in dieser Reihenfolge'],
  en: ['Taskpilot im App Store', 'Englisch', 'Kopfzeile der Produktseite', 'Bild in den Suchergebnissen', 'Bildschirmfotos, in dieser Reihenfolge'] }[sp];
const name = { de: 'deutsch', en: 'englisch' }[sp];
writeFileSync(ziel, `<!doctype html><meta charset="utf-8"><style>${CSS}
body{width:2400px;height:2858px;background:#fff;color:#141B25;padding:72px;overflow:hidden}
.o{display:flex;justify-content:space-between;align-items:baseline;font-size:52px;font-weight:650;letter-spacing:-.025em;margin-bottom:44px}.o span:last-child{font-weight:450;color:#58606A}
h2{font-size:25px;font-weight:550;color:#58606A;letter-spacing:-.005em;margin:0 0 14px}img{display:block;border-radius:26px}
.a{display:flex;gap:28px;margin-bottom:46px}.g{display:grid;grid-template-columns:repeat(5,1fr);gap:28px}.g img{width:100%}
</style><body><div class="o"><span>${T[0]}</span><span>${T[1]}</span></div>
<div class="a"><div><h2>${T[2]}</h2><img src="file://${von}/neu-kopfzeile-${name}.png" style="height:581.3px"></div><div><h2>${T[3]}</h2><img src="file://${von}/neu-suchbild-${name}.png" style="height:581.3px"></div></div>
<h2>${T[4]}</h2><div class="g">${BILDER.map((b) => `<img src="file://${von}/neu-${sp}-${b.id}.png">`).join('')}</div></body>`);
