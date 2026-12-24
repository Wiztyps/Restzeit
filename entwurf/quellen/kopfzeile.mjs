// Kopfzeile der Produktseite im App Store (ab iOS 27): 3840 x 1646, PNG ohne Transparenz.
// Zeigt das Widget „Ablaufende Zeit“ über die ganze Breite: ein Strich je Tag, Koralle ist heute, der hohe Strich das Ziel.
// Wichtiges liegt in Apples sicherem Bereich (x 1097, y 493, 1646 x 661), links und rechts läuft nur die Skala weiter.
// Aufruf: node kopfzeile.mjs [Zielordner]   ->  kopfzeile-de.html, kopfzeile-en.html
import { writeFileSync, mkdirSync } from 'node:fs';

const ziel = process.argv[2] ?? '/home/claude/design/shots/kopfzeile';
mkdirSync(ziel, { recursive: true });

const B = 3840, H = 1646;
const sicher = { x: 1097, y: 493, b: 1646, h: 661 };
const rand = 44;                                  // Luft innerhalb des sicheren Bereichs
const links = sicher.x + rand, rechts = sicher.x + sicher.b - rand;
const TAGE = 46;
const schritt = (rechts - links) / TAGE;          // heute links, Ziel rechts, dazwischen genau 46 Tage
const boden = sicher.y + sicher.h - 34;

function skala() {
  const teile = [];
  const dick = 11;
  const vor = Math.ceil(links / schritt) + 1, nach = Math.ceil((B - rechts) / schritt) + 1;
  for (let i = -vor; i <= TAGE + nach; i++) {
    const x = links + i * schritt;
    let hoehe = 74, farbe = '#FFFFFF', deck = 1;
    // Wochen vom Ziel aus gezählt, wie im Widget
    if ((TAGE - i) % 7 === 0) hoehe = 104;
    if (i < 0) deck = 0.34 * Math.max(0, 1 - Math.pow(-i / vor, 1.5));
    if (i === 0) { farbe = '#FA9A7C'; hoehe = 104; }
    if (i === TAGE) hoehe = 170;
    if (i > TAGE) deck = 0.15 * Math.max(0, 1 - Math.pow((i - TAGE) / nach, 1.3));
    if (deck <= 0.004) continue;
    teile.push(`<rect x="${(x - dick / 2).toFixed(2)}" y="${boden - hoehe}" width="${dick}" height="${hoehe}" rx="${dick / 2}" fill="${farbe}" fill-opacity="${deck.toFixed(3)}"/>`);
  }
  return teile.join('');
}

function seite({ titel, datum, einheit, uhr }) {
  return `<!doctype html><meta charset="utf-8"><style>
@font-face{font-family:Inter;src:url(file:///home/claude/design/fonts/node_modules/@fontsource-variable/inter/files/inter-latin-opsz-normal.woff2) format("woff2");font-weight:100 900}
*{margin:0;box-sizing:border-box}
body{width:${B}px;height:${H}px;overflow:hidden;position:relative;color:#fff;font-family:Inter;font-optical-sizing:auto;
 background:linear-gradient(180deg,#3B5D8A 0%,#2A4F80 38%,#1D4274 72%,#1A3D6D 100%)}
svg{position:absolute;inset:0}
.z{position:absolute;left:${links - 4}px;width:${rechts - links + 8}px;display:flex;justify-content:space-between;align-items:baseline}
.t{top:${sicher.y + 26}px;font-size:92px;font-weight:600;letter-spacing:-.022em;line-height:1.1}
.t span:last-child{font-size:66px;font-weight:450;letter-spacing:-.01em;opacity:.74}
.n{top:${sicher.y + 158}px;line-height:1}
.n b{font-size:304px;font-weight:600;letter-spacing:-.028em;margin-left:-9px}
.n i{font-style:normal;font-size:96px;font-weight:500;letter-spacing:-.015em;opacity:.82;margin-left:30px}
.u{font-size:142px;font-weight:500;letter-spacing:-.02em;font-feature-settings:"tnum"}
</style><body><svg width="${B}" height="${H}" viewBox="0 0 ${B} ${H}">${skala()}</svg>
<div class="z t"><span>${titel}</span><span>${datum}</span></div>
<div class="z n"><span><b>${TAGE}</b><i>${einheit}</i></span><span class="u">${uhr}</span></div></body>`;
}

const texte = {
  de: { titel: 'Urlaub am Gardasee', datum: 'Mo. 8. Feb.', einheit: 'Tage', uhr: '4:52:01' },
  en: { titel: 'Holiday at Lake Garda', datum: 'Mon, Feb 8', einheit: 'days', uhr: '4:52:01' }
};
for (const [k, t] of Object.entries(texte)) writeFileSync(`${ziel}/kopfzeile-${k}.html`, seite(t));
console.log(ziel, `Schritt ${schritt.toFixed(2)} px, ${TAGE} Tage zwischen x ${links} und ${rechts}`);
