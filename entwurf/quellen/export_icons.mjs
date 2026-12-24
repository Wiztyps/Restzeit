// Schreibt alle App-Symbole als SVG nach /tmp/icons und die Asset-Ordner der App
import fs from 'fs';
import { file, hannah } from './icons3.mjs';
import { IDS } from './themes.mjs';
const out = '/tmp/icons'; fs.rmSync(out, { recursive: true, force: true }); fs.mkdirSync(out, { recursive: true });
const themes = [...IDS, 'hannahconda'], list = [];
for (const t of themes) list.push([t === 'marine' ? 'AppIcon' : `AppIcon-treppe-${t}`, 'treppe', t]);
for (const t of themes) list.push([`AppIcon-uhr-${t}`, 'uhr', t]);
list.push(['AppIcon-schlange', 'schlange', 'hannahconda'], ['AppIcon-schlange-marine', 'schlange', 'hannahmarine']);
for (const [name, k, t] of list) for (const m of ['light', 'dark', 'tinted']) fs.writeFileSync(`${out}/${name}__${m}.svg`, file(k, t, m));
fs.writeFileSync(`${out}/list.json`, JSON.stringify(list.map(([n]) => n)));
// Schlange in Marine für die Anzeige in der App, mit eigenem Hintergrund
for (const m of ['light', 'dark']) fs.writeFileSync(`${out}/LogoSchlangeMarine__${m}.svg`, `<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">${hannah(m, 'x', false, 'marine')}</svg>`);
// Reiter „Schlange“: schwarz auf durchsichtig, iOS färbt es ein
import { glyph, GLYPH } from './tabschlange.mjs';
fs.writeFileSync(`${out}/TabSchlange.svg`, `<svg xmlns="http://www.w3.org/2000/svg" width="28" height="28" viewBox="0 0 28 28">${glyph(GLYPH)}</svg>`);
console.log(list.length, 'Symbole');
