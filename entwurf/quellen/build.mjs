import fs from 'fs';
import * as v1 from './v1_kante.mjs';
import * as v2 from './v2_blaupause.mjs';
import * as v3 from './v3_messwerk.mjs';
import * as v4 from './v4_abfahrt.mjs';
import * as v5 from './v5_raster.mjs';
import * as v6 from './v6_arbeit.mjs';
import * as v7 from './v7_hannah.mjs';
const out = '/home/claude/design/project';
const files = {
  'Main.dc.html': v1.zeit('light'),
  'kante-listen.dc.html': v1.listen('dark'),
  'kante-statistik.dc.html': v1.statistik('light'),
  'kante-symbol.dc.html': v1.symbol(),
  'blaupause-zeit.dc.html': v2.zeit('light'),
  'blaupause-listen.dc.html': v2.listen('dark'),
  'blaupause-statistik.dc.html': v2.statistik('light'),
  'blaupause-symbol.dc.html': v2.symbol(),
  'messwerk-zeit.dc.html': v3.zeit('light'),
  'messwerk-listen.dc.html': v3.listen('dark'),
  'messwerk-statistik.dc.html': v3.statistik('light'),
  'messwerk-symbol.dc.html': v3.symbol(),
  'abfahrt-zeit.dc.html': v4.zeit('light'),
  'abfahrt-listen.dc.html': v4.listen('dark'),
  'abfahrt-statistik.dc.html': v4.statistik('light'),
  'abfahrt-symbol.dc.html': v4.symbol(),
  'raster-zeit.dc.html': v5.zeit('light'),
  'raster-listen.dc.html': v5.listen('dark'),
  'raster-statistik.dc.html': v5.statistik('light'),
  'raster-symbol.dc.html': v5.symbol(),
  'arbeit-zeit.dc.html': v6.zeit(),
  'arbeit-einstellungen.dc.html': v6.einstellungen(),
  'hannahconda-schlange.dc.html': v7.schlange('light'),
  'hannahconda-belohnung.dc.html': v7.belohnung('light'),
  'hannahconda-dunkel.dc.html': v7.schlange('dark')
};
for (const [n, h] of Object.entries(files)) fs.writeFileSync(`${out}/${n}`, h);
// Vorschau: alle nebeneinander mit lokalen Schriften
const css = `@font-face{font-family:Inter;src:url(file:///home/claude/design/fonts/node_modules/@fontsource-variable/inter/files/inter-latin-wght-normal.woff2);font-weight:100 900}
@font-face{font-family:Archivo;src:url(file:///home/claude/design/fonts/node_modules/@fontsource-variable/archivo/files/archivo-latin-wdth-normal.woff2);font-weight:100 900;font-stretch:62% 125%}
@font-face{font-family:'Geist Mono';src:url(file:///home/claude/design/fonts/node_modules/@fontsource-variable/geist-mono/files/geist-mono-latin-wght-normal.woff2);font-weight:100 900}
@font-face{font-family:Nunito;src:url(file:///home/claude/design/fonts/node_modules/@fontsource-variable/nunito/files/nunito-latin-wght-normal.woff2);font-weight:200 1000}`;
for (const [n, h] of Object.entries(files)) fs.writeFileSync(`/home/claude/design/shots/${n.replace('.dc.html', '')}.html`, h.replace(/<link[^>]+>/, '').replace(/<script src[^>]+><\/script>/, '').replace('<style>', `<style>${css}`));
console.log(Object.keys(files).join('\n'));

const rows = [
  ['1  Kante', ['Main', 'kante-listen', 'kante-statistik', 'kante-symbol'], ['Kante, Zeit, hell', 'Kante, Listen, dunkel', 'Kante, Statistik', 'Kante, Symbol und Widgets']],
  ['2  Blaupause', ['blaupause-zeit', 'blaupause-listen', 'blaupause-statistik', 'blaupause-symbol'], ['Blaupause, Zeit, hell', 'Blaupause, Listen, dunkel', 'Blaupause, Statistik', 'Blaupause, Symbol und Widgets']],
  ['3  Messwerk', ['messwerk-zeit', 'messwerk-listen', 'messwerk-statistik', 'messwerk-symbol'], ['Messwerk, Zeit, hell', 'Messwerk, Listen, dunkel', 'Messwerk, Statistik', 'Messwerk, Symbol und Widgets']],
  ['4  Abfahrt', ['abfahrt-zeit', 'abfahrt-listen', 'abfahrt-statistik', 'abfahrt-symbol'], ['Abfahrt, Zeit, hell', 'Abfahrt, Listen, dunkel', 'Abfahrt, Statistik', 'Abfahrt, Symbol und Widgets']],
  ['5  Raster', ['raster-zeit', 'raster-listen', 'raster-statistik', 'raster-symbol'], ['Raster, Zeit, hell', 'Raster, Listen, dunkel', 'Raster, Statistik', 'Raster, Symbol und Widgets']],
  ['Arbeitsansicht und Einstellungen', ['arbeit-zeit', 'arbeit-einstellungen'], ['Arbeit, Zeit, hell', 'Einstellungen, Darstellung, dunkel']],
  ['Hannahconda Beta', ['hannahconda-schlange', 'hannahconda-belohnung', 'hannahconda-dunkel'], ['Schlange, hell', 'Belohnungen', 'Schlange, dunkel']]
];
const idx = { v: 3, createdOnFiles: { v: 1, at: new Date().toISOString().replace(/\.\d+Z/, 'Z') }, title: 'Restzeit 1.1 – fünf Stilvarianten', launch: { view: 'canvas' }, pages: [], boards: {}, order: [], notes: {}, designSystems: [] };
rows.forEach(([name, list, titles], r) => {
  const y = r * 1200;
  list.forEach((n, i) => { idx.boards[`${n}.dc.html`] = { x: i * 470, y, w: 390, h: 844, title: titles[i] }; idx.order.push(`${n}.dc.html`); });
  idx.notes[`row${r + 1}`] = { x: 0, y: y - 250, text: name, kind: 'title1', maxW: Math.max(1, list.length) * 470 - 80 };
});
fs.writeFileSync(`${out}/canvas.json`, JSON.stringify(idx, null, 1));
