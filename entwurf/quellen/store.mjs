// Bilder für die Seite im App Store: zehn Bildschirmfotos (1206 x 2622), Kopfzeile (3840 x 1646), Suchbild (3840 x 2560).
// Durchgehendes Motiv: Die Zeitskala aus dem Widget läuft von Bild zu Bild ab, von 46 Tagen bis „Heute“.
// Aufruf: node store.mjs <Ordner mit den echten Aufnahmen de/ und en/> <Zielordner>
import { writeFileSync, mkdirSync, existsSync } from 'node:fs';

const [ROH, ZIEL] = [process.argv[2] ?? '/home/claude/store11/roh', process.argv[3] ?? '/home/claude/store11/seiten'];
const SCHRIFT = '/home/claude/design/fonts/node_modules/@fontsource-variable/inter/files/inter-latin-opsz-normal.woff2';
const B = 1206, H = 2622, RAND = 88;

// Verläufe je Farbthema: oben, unten, Schrift, Koralle bzw. Signalfarbe
export const FARBEN = {
  marine: { o: '#3D608E', u: '#173A69', text: '#FFFFFF', signal: '#FA9A7C' },
  hell: { o: '#F3F6FC', u: '#DDE6F3', text: '#141B25', signal: '#E8623C', skala: '#1D4274' },
  tanne: { o: '#3F7659', u: '#174C35', text: '#FFFFFF', signal: '#F9BE6D' },
  pflaume: { o: '#775385', u: '#4A2B58', text: '#FFFFFF', signal: '#F6C27A' },
  graphit: { o: '#4A4E56', u: '#23262C', text: '#FFFFFF', signal: '#F2CF5B' },
  arbeit: { o: '#41636E', u: '#1B343D', text: '#FFFFFF', signal: '#F5B498' },
  pink: { o: '#FFE9F1', u: '#FBC9DC', text: '#3B0F27', signal: '#D6246E', skala: '#8E1A4C' }
};

const TAGE = 46;
export const BILDER = [
  { id: '01-uebersicht', roh: 'alles', farbe: 'marine', tage: 46,
    de: ['Wie viel Zeit<br>bleibt noch?', 'Aufgaben, Fristen und Termine, nach Dringlichkeit sortiert.'],
    en: ['How much time<br>is left?', 'Tasks, deadlines and events, sorted by urgency.'] },
  { id: '02-widgets', roh: 'widgets', farbe: 'hell', tage: 41,
    de: ['Ein Blick<br>genügt.', 'Widgets zeigen, was ansteht, und zählen live herunter.'],
    en: ['One glance<br>is enough.', 'Widgets show what’s coming up and count down live.'] },
  { id: '03-ein-satz', roh: 'schreiben', farbe: 'marine', tage: 36,
    de: ['Ein Satz<br>genügt.', 'Tippen oder sprechen. Datum, Uhrzeit und Ort erkennt die App.'],
    en: ['One sentence<br>is enough.', 'Type or speak. The app picks out date, time and place.'] },
  { id: '04-kalender', roh: 'kalender', farbe: 'hell', tage: 31,
    de: ['Einmal abhaken,<br>überall erledigt.', 'Gleicht sich von selbst mit Kalender und Erinnerungen ab.'],
    en: ['Check it off once,<br>done everywhere.', 'Stays in sync with Calendar and Reminders by itself.'] },
  { id: '05-nichts-geht-unter', roh: 'eintrag-tanne', farbe: 'tanne', tage: 26,
    de: ['Nichts<br>geht unter.', 'Ölwechsel, Filter, Vorsorge:<br>Der nächste Termin zählt ab der Erledigung.'],
    en: ['Nothing<br>slips through.', 'Oil change, filters, checkups:<br>the next date counts from the day you did it.'] },
  { id: '06-listen', roh: 'listen', farbe: 'hell', tage: 21,
    de: ['Alles an<br>seinem Platz.', 'Eigene Listen. Was gerade stört, blendest du aus.'],
    en: ['Everything<br>in its place.', 'Your own lists. Hide what you don’t need right now.'] },
  { id: '07-statistik', roh: 'statistik-pflaume', farbe: 'pflaume', tage: 15,
    de: ['Schaffst du<br>deine Termine?', 'Die Statistik beantwortet genau diese Frage.'],
    en: ['Do you meet<br>your deadlines?', 'The statistics answer exactly this question.'] },
  { id: '08-arbeit', roh: 'arbeit', farbe: 'arbeit', tage: 10,
    de: ['Feierabend<br>ist Feierabend.', 'Privat und Arbeit getrennt. Umschalten mit einem Tipp oder einem Fokus.'],
    en: ['Work stays<br>at work.', 'Personal and work, kept apart. Switch with a tap or a Focus.'] },
  { id: '09-farben', roh: ['alles', 'pflaume', 'tanne-dunkel', 'graphit-dunkel'], farbe: 'graphit', tage: 5,
    de: ['Vier Farben,<br>hell und dunkel.', 'Dazu drei App-Symbole zur Wahl.'],
    en: ['Four colors,<br>light and dark.', 'Plus three app icons to choose from.'] },
  { id: '10-schlange', roh: 'schlange', farbe: 'pink', tage: 0,
    de: ['Und zum Spaß:<br>eine Schlange.', 'Im Spielmodus füttert sie alles,<br>was du erledigst.'],
    en: ['And for fun:<br>a snake.', 'In playful mode, everything<br>you finish feeds it.'] }
];
const WORTE = {
  de: { ziel: 'Urlaub am Gardasee', tage: (n) => (n === 0 ? 'Heute' : `${n} Tage`) },
  en: { ziel: 'Trip to Lake Garda', tage: (n) => (n === 0 ? 'Today' : `${n} days`) }
};

// Skala über die ganze Bildbreite: ein Strich je Tag, Wochen länger, links verblasst das Vergangene.
export function skala({ x0, x1, y, tage, farbe, signal, dick = 7, h = [34, 50, 78] }) {
  const s = (x1 - x0) / TAGE, heute = TAGE - tage;
  let aus = '';
  for (let i = 0; i <= TAGE; i++) {
    const woche = (TAGE - i) % 7 === 0;
    let hoehe = woche ? h[1] : h[0], f = farbe, deck = i < heute ? 0.3 : 1;
    if (i === TAGE) hoehe = h[2];
    if (i === heute) { f = signal; deck = 1; hoehe = i === TAGE ? h[2] : h[1]; }
    aus += `<rect x="${(x0 + i * s - dick / 2).toFixed(2)}" y="${y - hoehe}" width="${dick}" height="${hoehe}" rx="${dick / 2}" fill="${f}" fill-opacity="${deck}"/>`;
  }
  return aus;
}

// Gerät: schlicht, ohne Marke. Die Aufnahme bleibt unverändert, nur die Insel kommt dazu.
export function telefon(src, breite, { x, y, schatten = 1 } = {}) {
  const f = breite / B, r = Math.round(186 * f), rahmen = Math.round(26 * f);
  return `<div class="tel" style="left:${x}px;top:${y}px;width:${breite + 2 * rahmen}px;height:${Math.round(H * f) + 2 * rahmen}px;padding:${rahmen}px;border-radius:${r + rahmen}px;box-shadow:0 ${50 * f}px ${120 * f}px rgba(5,14,30,${0.38 * schatten}),0 ${10 * f}px ${26 * f}px rgba(5,14,30,${0.24 * schatten}),inset 0 0 0 ${Math.max(2, 3 * f)}px rgba(255,255,255,.16)">
<img src="${src}" style="border-radius:${r}px"><i style="width:${378 * f}px;height:${111 * f}px;top:${rahmen + 42 * f}px;border-radius:${60 * f}px"></i></div>`;
}

export const CSS = `@font-face{font-family:Inter;src:url(file://${SCHRIFT}) format("woff2");font-weight:100 900}
*{margin:0;box-sizing:border-box}body{overflow:hidden;position:relative;font-family:Inter;font-optical-sizing:auto;-webkit-font-smoothing:antialiased}
svg{position:absolute;inset:0}.tel{position:absolute;background:#0A0E15}.tel img{display:block;width:100%;height:100%;object-fit:cover}
.tel i{position:absolute;left:50%;transform:translateX(-50%);background:#000}`;

export function bild(b, sprache) {
  const f = FARBEN[b.farbe], w = WORTE[sprache], [kopf, unter] = b[sprache];
  const pfad = (n) => { const p = `${ROH}/${sprache}/${n}.png`; if (!existsSync(p)) console.warn('fehlt:', p); return 'file://' + p; };
  const sk = f.skala ?? f.text;
  let geraete;
  if (Array.isArray(b.roh)) {
    // Vier Farben in einem Gerät: Die Aufnahmen sind deckungsgleich, jede zeigt einen senkrechten Streifen.
    const br = 980, x = (B - br) / 2 - Math.round(26 * br / B), y = 862, n = b.roh.length;
    const streifen = b.roh.map((r, i) => `<img src="${pfad(r)}" style="position:absolute;left:0;top:0;width:100%;height:100%;clip-path:inset(0 ${(100 - (i + 1) * 100 / n).toFixed(4)}% 0 ${(i * 100 / n).toFixed(4)}%)">`).join('');
    geraete = telefon(pfad(b.roh[0]), br, { x, y }).replace(/<img [^>]*>/, `<div style="position:relative;width:100%;height:100%;overflow:hidden;border-radius:${Math.round(186 * br / B)}px">${streifen}</div>`);
  } else {
    const br = b.breite ?? 980;
    geraete = telefon(pfad(b.roh), br, { x: (B - br) / 2 - Math.round(26 * br / B), y: b.oben ?? 862 });
  }
  return `<!doctype html><meta charset="utf-8"><style>${CSS}
body{width:${B}px;height:${H}px;color:${f.text};background:linear-gradient(180deg,${f.o},${f.u} 78%)}
.z{position:absolute;left:${RAND}px;right:${RAND}px;top:104px;display:flex;justify-content:space-between;font-size:41px;font-weight:600;letter-spacing:-.012em;line-height:1}
.z span:first-child{font-weight:500;opacity:.78}
h1{position:absolute;left:${RAND - 5}px;top:352px;font-size:138px;line-height:1.02;font-weight:650;letter-spacing:-.036em;white-space:nowrap}
p{position:absolute;left:${RAND}px;right:${RAND + 20}px;top:664px;font-size:50px;line-height:1.26;font-weight:450;letter-spacing:-.014em;opacity:.84;text-wrap:balance}
</style><body><div class="z"><span>${w.ziel}</span><span>${w.tage(b.tage)}</span></div>
<svg width="${B}" height="${H}">${skala({ x0: RAND + 4, x1: B - RAND - 4, y: 262, tage: b.tage, farbe: sk, signal: f.signal })}</svg>
<h1>${kopf}</h1><p>${unter}</p>${geraete}</body>`;
}

// Kopfzeile: 3840 x 1646, sicherer Bereich laut Apple 1646 x 661 ab (1097, 493). Links und rechts läuft nur die Skala weiter.
const KOPF = {
  de: { ziel: 'Urlaub am Gardasee', datum: 'Sa. 4. Juli', tage: 'Tage' },
  en: { ziel: 'Trip to Lake Garda', datum: 'Sat, Jul 4', tage: 'days' }
};
// Lange Skala: heute bei x0, Ziel bei x1, davor und danach verblassend bis zum Bildrand.
function weit({ x0, x1, y, b, dick, h }) {
  const s = (x1 - x0) / TAGE, vor = Math.ceil(x0 / s) + 1, nach = Math.ceil((b - x1) / s) + 1; let aus = '';
  for (let i = -vor; i <= TAGE + nach; i++) {
    let hoehe = (TAGE - i) % 7 === 0 ? h[1] : h[0], f = '#FFFFFF', deck = 1;
    if (i < 0) deck = 0.34 * Math.max(0, 1 - Math.pow(-i / vor, 1.5));
    if (i === 0) { f = '#FA9A7C'; hoehe = h[1]; }
    if (i === TAGE) hoehe = h[2];
    if (i > TAGE) deck = 0.15 * Math.max(0, 1 - Math.pow((i - TAGE) / nach, 1.3));
    if (deck > 0.004) aus += `<rect x="${(x0 + i * s - dick / 2).toFixed(2)}" y="${y - hoehe}" width="${dick}" height="${hoehe}" rx="${dick / 2}" fill="${f}" fill-opacity="${deck.toFixed(3)}"/>`;
  }
  return aus;
}
export function kopfzeile(sp) {
  const b = 3840, h = 1646, x0 = 1141, x1 = 2699, k = KOPF[sp];
  return `<!doctype html><meta charset="utf-8"><style>${CSS}
body{width:${b}px;height:${h}px;color:#fff;background:linear-gradient(180deg,#3D608E 0%,#2A4F80 38%,#1D4274 72%,#1A3D6D 100%)}
.z{position:absolute;left:${x0 - 4}px;width:${x1 - x0 + 8}px;display:flex;justify-content:space-between;align-items:baseline}
.t{top:519px;font-size:92px;font-weight:600;letter-spacing:-.022em;line-height:1.1}.t span:last-child{font-size:66px;font-weight:450;letter-spacing:-.01em;opacity:.74}
.n{top:651px;line-height:1}.n b{font-size:304px;font-weight:600;letter-spacing:-.028em;margin-left:-9px}.n i{font-style:normal;font-size:96px;font-weight:500;letter-spacing:-.015em;opacity:.82;margin-left:30px}
.u{font-size:142px;font-weight:500;letter-spacing:-.02em;font-feature-settings:"tnum"}
</style><body><svg width="${b}" height="${h}">${weit({ x0, x1, y: 1120, b, dick: 11, h: [74, 104, 170] })}</svg>
<div class="z t"><span>${k.ziel}</span><span>${k.datum}</span></div><div class="z n"><span><b>46</b><i>${k.tage}</i></span><span class="u">14:18:40</span></div></body>`;
}

// Suchbild: 3840 x 2560, sicherer Bereich 2168 x 1030 ab (836, 765)
export function suchbild(sp) {
  const b = 3840, h = 2560, kopf = { de: 'Wie viel Zeit<br>bleibt noch?', en: 'How much<br>time is left?' }[sp], unter = { de: 'Aufgaben, Fristen und Termine,<br>verbunden mit deinem Kalender.', en: 'Tasks, deadlines and events,<br>connected to your calendar.' }[sp];
  const br = 800;
  return `<!doctype html><meta charset="utf-8"><style>${CSS}
body{width:${b}px;height:${h}px;color:#fff;background:linear-gradient(180deg,#3D608E 0%,#28507F 42%,#173A69 100%)}
h1{position:absolute;left:830px;top:842px;font-size:216px;line-height:1.01;font-weight:650;letter-spacing:-.038em;white-space:nowrap}
p{position:absolute;left:842px;top:1318px;font-size:80px;line-height:1.28;font-weight:450;letter-spacing:-.016em;opacity:.86}
</style><body><svg width="${b}" height="${h}">${weit({ x0: 846, x1: 2120, y: 1740, b, dick: 11, h: [66, 94, 150] })}</svg>
<h1>${kopf}</h1><p>${unter}</p>${telefon('file://' + `${ROH}/${sp}/alles.png`, br, { x: 2190, y: 640, schatten: 1.3 })}</body>`;
}

if (process.argv[1]?.endsWith('/store.mjs') || process.argv[1] === 'store.mjs') {
  for (const sp of ['de', 'en']) {
    mkdirSync(`${ZIEL}/${sp}`, { recursive: true });
    for (const b of BILDER) writeFileSync(`${ZIEL}/${sp}/${b.id}.html`, bild(b, sp));
    writeFileSync(`${ZIEL}/kopfzeile-${sp}.html`, kopfzeile(sp));
    writeFileSync(`${ZIEL}/suchbild-${sp}.html`, suchbild(sp));
  }
  console.log('geschrieben nach', ZIEL);
}
