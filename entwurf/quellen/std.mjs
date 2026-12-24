// Standardansicht: das Aussehen der jetzigen App, glatter gezogen; Farben kommen aus dem Farbthema
import { app } from './icons3.mjs';
import { F, board, WEEKS } from './lib.mjs';
import { THEMES, NAMES, IDS } from './themes.mjs';
import { extra } from './extra.mjs';
const S = (w, s, l, x = '') => `font: ${w} ${s}px/${l}px ${F.sans}; ${x}`;
const num = 'font-variant-numeric: tabular-nums; letter-spacing: -0.01em;';
// Listenfarben: gleicher Farbton, in Hell etwas kräftiger als in Dunkel
export const LC = { light: { per: '#C2305E', hau: '#1F8A5B', fin: '#B4690E', aut: '#4A6FA5', fam: '#6B4FC3', arb: '#1C5D69' }, dark: { per: '#FF8FB0', hau: '#6FD3A2', fin: '#F0B45C', aut: '#9DBCEB', fam: '#B9A6FF', arb: '#7EC3CF' } };
// weiche Symbole (runde Enden) – näher an den SF Symbols der App
const Q = {
  check2: 'M4 7.2L5.8 9L9.2 5.4M12.5 7.2H20M4 16.4L5.8 18.2L9.2 14.6M12.5 16.4H20',
  calendar: 'M6.5 5H17.5A2.5 2.5 0 0 1 20 7.5V17.5A2.5 2.5 0 0 1 17.5 20H6.5A2.5 2.5 0 0 1 4 17.5V7.5A2.5 2.5 0 0 1 6.5 5ZM4 10H20M8 3V6.5M16 3V6.5',
  chart: 'M4 20H20M6.5 16V12M12 16V5M17.5 16V9',
  sliders: 'M4 8H9.3M14.7 8H20M4 16H7.3M12.7 16H20M12 5.3A2.7 2.7 0 1 1 12 10.7A2.7 2.7 0 1 1 12 5.3M10 13.3A2.7 2.7 0 1 1 10 18.7A2.7 2.7 0 1 1 10 13.3',
  plus: 'M12 5V19M5 12H19', check: 'M5.5 12.5L10 17L18.5 7.5', chev: 'M9 5.5L15.5 12L9 18.5',
  mic: 'M12 3A3 3 0 0 1 15 6V11A3 3 0 0 1 9 11V6A3 3 0 0 1 12 3ZM5.5 11A6.5 6.5 0 0 0 18.5 11M12 17.5V21',
  drop: 'M12 3.5C12 3.5 6 10 6 14.2A6 6 0 0 0 18 14.2C18 10 12 3.5 12 3.5Z',
  leaf: 'M5 20C5 9 10 5 20 4.5C20 14 15.5 18.5 9 18.5C7 18.5 5.7 17.2 5.7 15.5M5 20C6.5 15 9.5 12 14 10',
  note: 'M9 17.5V5.8L19 3.8V15.5M9 17.5A2.5 2.5 0 1 1 4 17.5A2.5 2.5 0 1 1 9 17.5M19 15.5A2.5 2.5 0 1 1 14 15.5A2.5 2.5 0 1 1 19 15.5',
  alarm: 'M6 16.5V11A6 6 0 0 1 18 11V16.5L19.5 18.5H4.5ZM10 21.3H14',
  gift: 'M4.5 9H19.5V12.5H4.5ZM6 12.5V20H18V12.5M12 9V20M12 9C12 9 11 4 8.3 4A2.4 2.4 0 0 0 8.3 9M12 9C12 9 13 4 15.7 4A2.4 2.4 0 0 1 15.7 9',
  heart: 'M12 20C12 20 4 15 4 9.3A4.3 4.3 0 0 1 12 7.2A4.3 4.3 0 0 1 20 9.3C20 15 12 20 12 20Z',
  house: 'M4 11.5L12 4.5L20 11.5M6 10V19.5H18V10M10 19.5V14.5H14V19.5',
  euro: 'M18 6.8A7 7 0 1 0 18 17.2M4 10.3H13.5M4 13.7H12.5',
  car: 'M4 16.5V12.5L6.2 7.2A1.8 1.8 0 0 1 7.9 6H16.1A1.8 1.8 0 0 1 17.8 7.2L20 12.5V16.5A1 1 0 0 1 19 17.5H5A1 1 0 0 1 4 16.5ZM4.5 12.3H19.5M6.5 17.5V19.5M17.5 17.5V19.5',
  people: 'M9 11A3.2 3.2 0 1 0 9 4.6A3.2 3.2 0 0 0 9 11ZM3 19.5C3 16 5.5 14 9 14S15 16 15 19.5M15.5 4.9A3 3 0 0 1 15.5 10.7M17 14.3C19.5 14.9 21 16.8 21 19.5',
  bike: 'M6 19.5A3.5 3.5 0 1 0 6 12.5A3.5 3.5 0 0 0 6 19.5ZM18 19.5A3.5 3.5 0 1 0 18 12.5A3.5 3.5 0 0 0 18 19.5ZM6 16L9.5 8.5H15L18 16M9.5 8.5L13 16H6M15 8.5L14.3 5.5H16.8M8 6H11',
  star: 'M12 3.5L14.6 9L20.5 9.7L16.1 13.7L17.3 19.6L12 16.6L6.7 19.6L7.9 13.7L3.5 9.7L9.4 9Z',
  sun: 'M12 8A4 4 0 1 1 12 16A4 4 0 1 1 12 8M12 3V4.8M12 19.2V21M3 12H4.8M19.2 12H21M5.6 5.6L6.9 6.9M17.1 17.1L18.4 18.4M18.4 5.6L17.1 6.9M6.9 17.1L5.6 18.4',
  search: 'M10.5 17A6.5 6.5 0 1 0 10.5 4A6.5 6.5 0 0 0 10.5 17ZM15.3 15.3L20 20',
  sync: 'M19.5 9.5A8 8 0 0 0 5 8M4.5 14.5A8 8 0 0 0 19 16M5 3.8V8H9.2M19 20.2V16H14.8',
  tray: 'M4 13.5L6.6 6.3A2 2 0 0 1 8.5 5H15.5A2 2 0 0 1 17.4 6.3L20 13.5V17A2 2 0 0 1 18 19H6A2 2 0 0 1 4 17ZM4 13.5H8.5A3.5 3.5 0 0 0 15.5 13.5H20',
  list: 'M9.5 6.5H20M9.5 12H20M9.5 17.5H20M5 6.5H5.01M5 12H5.01M5 17.5H5.01',
  filter: 'M4 7H20M7 12H17M10 17H14', eyeoff: 'M4 4L20 20M9.9 5.6A9.6 9.6 0 0 1 12 5.4C17 5.4 20.4 9.6 21.5 12A15 15 0 0 1 18.6 15.7M14.6 17.9A9.4 9.4 0 0 1 12 18.6C7 18.6 3.6 14.4 2.5 12A15.6 15.6 0 0 1 6.4 7.4M9.9 9.9A3 3 0 0 0 14.1 14.1',
  warn: 'M12 7.8V12.8M12 16.2V16.3M12 21A9 9 0 1 0 12 3A9 9 0 0 0 12 21Z'
};
const R = (n, size, color, sw = 1.9) => `<svg aria-hidden="true" width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="${color}" stroke-width="${sw}" stroke-linejoin="round" stroke-linecap="round" style="display: block; flex: none"><path d="${Q[n]}"></path></svg>`;
const B = 'appearance: none; border: 0; background: transparent; padding: 0; margin: 0; color: inherit;';

export const status = (t) => `<div aria-hidden="true" style="position: absolute; left: 0; right: 0; top: 0; height: 50px; padding: 17px 30px 0 44px; box-sizing: border-box; display: flex; justify-content: space-between; ${S(650, 16, 20)}; color: ${t.ink}"><span>9:41</span><span style="display: flex; align-items: center; gap: 6px"><svg width="18" height="12" viewBox="0 0 18 12"><path d="M1 8h2v3H1zM5.4 6h2v5h-2zM9.8 3.5h2V11h-2zM14.2 1h2v10h-2z" fill="${t.ink}"></path></svg><svg width="26" height="12" viewBox="0 0 26 12"><rect x="0.6" y="0.6" width="21.8" height="10.8" rx="3" fill="none" stroke="${t.ink}" stroke-opacity="0.5"></rect><rect x="2.2" y="2.2" width="15" height="7.6" rx="1.6" fill="${t.ink}"></rect><path d="M24 4.2v3.6" stroke="${t.ink}" stroke-opacity="0.6" stroke-width="1.6" stroke-linecap="round"></path></svg></span></div>`;
export const tabs = (t, act) => `
<nav style="position: absolute; left: 0; right: 0; bottom: 0; height: 82px; display: flex; padding: 0 8px; background: ${t.card}; border-top: 1px solid ${t.line}">
${[['Übersicht', 'check2'], ['Kalender', 'calendar'], ['Statistik', 'chart'], ['Einstellungen', 'sliders']].map(([n, i], k) => `<button style="${B} flex: 1 1 0; padding-top: 10px; display: flex; flex-direction: column; align-items: center; gap: 4px; color: ${k === act ? t.accent : t.ink2}; ${S(k === act ? 650 : 500, 11, 14)}">${R(i, 24, k === act ? t.accent : t.ink2, k === act ? 2.1 : 1.7)}${n}</button>`).join('')}
</nav>`;
const roundBtn = (t, i, label, filled) => `<button aria-label="${label}" style="${B} width: 40px; height: 40px; border-radius: 12px; display: grid; place-items: center; background: ${filled ? t.accent : t.card}; border: ${filled ? '0' : `1px solid ${t.line}`}; box-sizing: border-box">${R(i, 20, filled ? t.onAccent : t.ink, 2)}</button>`;
const head = (t, title, sub, right) => `<header style="display: flex; align-items: flex-end; justify-content: space-between; height: 58px"><div><div style="${S(500, 13, 17)}; color: ${t.ink2}">${sub}</div><h1 style="margin: 2px 0 0; ${S(720, 31, 36)}; letter-spacing: -0.025em">${title}</h1></div><div style="display: flex; gap: 8px">${right}</div></header>`;
export const seg = (t, names, act, h = 36) => `<div style="display: flex; padding: 3px; gap: 2px; border-radius: 11px; background: ${t.fill}">${names.map((n, i) => `<button style="${B} flex: 1 1 0; height: ${h - 4}px; border-radius: 8px; background: ${i === act ? t.raised : 'transparent'}; color: ${i === act ? t.ink : t.ink2}; ${S(i === act ? 650 : 550, 14, 18)}${i === act ? '; box-shadow: 0 1px 2px rgba(0,0,0,0.10)' : ''}">${n}</button>`).join('')}</div>`;
const ring = (t, c, size = 24, on) => `<span style="width: ${size}px; height: ${size}px; box-sizing: border-box; border-radius: 50%; border: 1.75px solid ${c}; background: ${on ? c : 'transparent'}; display: grid; place-items: center">${on ? R('check', size * 0.6, t.card, 3) : ''}</span>`;
const tile = (t, c, i, size = 24, r = 0.29) => `<span style="width: ${size}px; height: ${size}px; border-radius: ${Math.round(size * r)}px; background: ${c}; display: grid; place-items: center">${R(i, size * 0.62, t.card, 2.1)}</span>`;
const val = (t, d, tint, u) => d === null ? '' : d === 'heute' || /:/.test(d) || d === 'morgen' ? `<span style="${S(650, 16, 20, num)}; color: ${tint}">${d === 'heute' ? 'Heute' : d === 'morgen' ? 'Morgen' : d}</span>` : `<span style="text-align: right"><span style="display: block; ${S(680, 20, 22, num)}; color: ${tint}">${d}</span><span style="display: block; ${S(500, 11.5, 14)}; color: ${t.ink2}">${u ?? (Math.abs(parseInt(d.replace('−', '-'))) === 1 ? 'Tag' : 'Tage')}</span></span>`;
export function row(t, c, x, last) {
  const tint = x.d === null ? t.ink2 : String(x.d).startsWith('−') ? t.over : x.d === 'heute' || /:/.test(x.d) ? t.accent : t.ink;
  return `<div style="display: flex; align-items: center; min-height: 60px; padding: 0 14px 0 14px; gap: 12px"><button aria-label="${x.ev ? 'Öffnen' : 'Erledigen'}" style="${B} width: 24px; height: 44px; display: grid; place-items: center; flex: none">${x.ev ? tile(t, c, x.i) : ring(t, c)}</button><div style="flex: 1 1 0; min-width: 0; display: flex; align-items: center; gap: 10px; min-height: 60px; border-bottom: ${last ? 0 : 1}px solid ${t.line}; box-sizing: border-box"><div style="flex: 1 1 0; min-width: 0"><div style="${S(600, 16, 21)}; letter-spacing: -0.01em; white-space: nowrap; overflow: hidden; text-overflow: ellipsis">${x.t}</div><div style="margin-top: 1px; display: flex; align-items: center; gap: 5px; ${S(450, 13, 17)}; color: ${t.ink2}; white-space: nowrap; overflow: hidden">${x.ev ? '' : R(x.i, 14, c, 2)}<span style="overflow: hidden; text-overflow: ellipsis">${x.m}</span></div></div>${val(t, x.d, tint, x.u)}</div></div>`;
}
const card = (t, inner, extra = '') => `<div style="background: ${t.card}; border-radius: 14px; overflow: hidden; ${extra}">${inner}</div>`;
const sec = (t, n, k, c) => `<h2 style="margin: 0; padding: 16px 4px 7px; display: flex; justify-content: space-between; ${S(620, 14, 18)}; color: ${c ?? t.ink2}"><span>${n}</span><span style="${num} font-weight: 500; color: ${t.ink2}">${k ?? ''}</span></h2>`;
const entry = (t) => `<div aria-hidden="true" style="position: absolute; left: 0; right: 0; bottom: 82px; height: 92px; background: linear-gradient(${t.page}00, ${t.page} 42%)"></div><div style="position: absolute; left: 16px; right: 16px; bottom: 94px; height: 50px; display: flex; align-items: center; gap: 4px; padding: 0 5px 0 16px; box-sizing: border-box; background: ${t.card}; border: 1px solid ${t.line}; border-radius: 15px; box-shadow: 0 6px 20px rgba(0,0,0,0.08)"><span style="flex: 1 1 0; ${S(450, 16, 20)}; color: ${t.ink2}">Neuer Eintrag</span><button aria-label="Einsprechen" style="${B} width: 40px; height: 40px; display: grid; place-items: center">${R('mic', 21, t.accent, 2)}</button><button aria-label="Hinzufügen" style="${B} width: 40px; height: 40px; border-radius: 11px; background: ${t.accent}; display: grid; place-items: center">${R('plus', 20, t.onAccent, 2.4)}</button></div>`;
const root = (t) => `background: ${t.page}; color: ${t.ink}; padding: 50px 16px 0; font-family: ${F.sans}`;
// Kennzahlen: ein ruhiger Block in der Themenfarbe statt drei Kästen
const sum = (t, a, top = 12) => `<div style="margin-top: ${top}px; display: flex; background: ${t.main}; color: ${t.onMain}; border-radius: 14px; padding: 13px 0">${a.map(([v, n, hot], i) => `<div style="flex: 1 1 0; padding: 0 16px; border-left: ${i ? 1 : 0}px solid ${t.main2}"><div style="${S(700, 26, 30, num)}; color: ${hot ? t.sand : t.onMain}">${v}</div><div style="${S(520, 13, 17)}; opacity: 0.86">${n}</div></div>`).join('')}</div>`;

export const E = {
  bike: { t: 'Fahrrad zur Werkstatt', m: 'Persönlich', c: 'per', i: 'bike', d: null },
  book: { t: 'Fotobuch bestellen', m: 'Familie', c: 'fam', i: 'gift', d: null },
  attic: { t: 'Keller ausmisten', m: 'Haushalt', c: 'hau', i: 'tray', d: null },
  tyres: { t: 'Angebote für Reifen', m: 'Auto', c: 'aut', i: 'car', d: null },
  // Bereich „Arbeit“
  offer: { t: 'Angebot prüfen', m: 'Projekt Nord, Sa., 19. Dez.', c: 'arb', i: 'list', d: '−3' },
  bill: { t: 'Rechnung freigeben', m: 'Verwaltung, monatlich', c: 'fin', i: 'euro', d: 'heute' },
  meet: { t: 'Abstimmung Projekt Süd', m: 'Projekt Süd, bis 15:00', c: 'fam', i: 'people', d: '14:00', ev: true },
  files: { t: 'Vorlagen aufräumen', m: 'Verwaltung', c: 'fin', i: 'tray', d: null },
  course: { t: 'Fortbildung aussuchen', m: 'Verwaltung', c: 'fin', i: 'star', d: null },
  filter: { t: 'Wasserfilter wechseln', m: 'Haushalt, Sa., 19. Dez.', c: 'hau', i: 'drop', d: '−3' },
  plants: { t: 'Pflanzen gießen', m: 'Haushalt, wöchentlich', c: 'hau', i: 'leaf', d: 'heute' },
  school: { t: 'Weihnachtsfeier Schule', m: 'Familie, bis 19:30', c: 'fam', i: 'people', d: '17:00', ev: true },
  concert: { t: 'Konzert Stadthalle', m: 'Do., 31. Dez., 20:00', c: 'per', i: 'note', d: '9', ev: true },
  smoke: { t: 'Rauchmelder testen', m: 'Haushalt, jährlich', c: 'hau', i: 'alarm', d: '12' }
};
const more = (t) => `<button aria-label="Mehr" style="${B} width: 40px; height: 40px; border-radius: 12px; border: 1px solid ${t.line}; background: ${t.card}; box-sizing: border-box; display: flex; align-items: center; justify-content: center; gap: 3.5px">${[0, 1, 2].map(() => `<span style="width: 4px; height: 4px; border-radius: 2px; background: ${t.ink}"></span>`).join('')}</button>`;
const chevD = (c) => `<svg aria-hidden="true" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="${c}" stroke-width="3" stroke-linejoin="round" stroke-linecap="round" style="display: block"><path d="M5 9L12 16L19 9"></path></svg>`;
/** Letzte Zeile eines zugeklappten Abschnitts */
const weitere = (t, n) => `<button style="${B} width: 100%; height: 44px; padding: 0 14px; display: flex; align-items: center; gap: 12px; color: ${t.accent}; ${S(560, 15, 20)}"><span style="width: 24px; display: grid; place-items: center">${chevD(t.accent)}</span>${n} weitere anzeigen</button>`;
const rows = (t, c, list, tail = '') => card(t, list.map((x, i) => row(t, c[x.c], x, !tail && i === list.length - 1)).join('') + tail);
/** Mit getrennten Bereichen steht oben der Umschalter statt des Datums. Sonst ist in beiden alles gleich. */
const bereichKopf = (t, act) => `<header style="position: relative; height: 86px"><div style="width: 176px; margin: 0 auto; padding-top: 3px">${seg(t, ['Privat', 'Arbeit'], act, 34)}</div><div style="position: absolute; right: 0; top: 0; display: flex; gap: 6px">${roundBtn(t, 'filter', 'Ein- und ausblenden')}${more(t)}</div><h1 style="position: absolute; left: 0; bottom: 0; margin: 0; ${S(720, 31, 36)}; letter-spacing: -0.025em">${['Privat', 'Arbeit'][act]}</h1></header>`;
const ansicht = (t, c, kopf, zahlen, teile) => `${status(t)}
${kopf}
<div style="margin-top: 14px">${seg(t, ['Alles', 'Listen'], 0)}</div>
${sum(t, zahlen)}
${teile.map(([n, v, list, tail, col]) => sec(t, n, v, col) + rows(t, c, list, tail)).join('\n')}
${entry(t)}${tabs(t, 0)}`;
const datumKopf = (t) => head(t, 'Taskpilot', 'Dienstag, 22. Dezember', roundBtn(t, 'filter', 'Ein- und ausblenden') + more(t));
export function zeit(k, mode) {
  const t = THEMES[k][mode], c = LC[mode];
  return board({ title: `${NAMES[k]} - ${mode === 'light' ? 'hell' : 'dunkel'}`, root: root(t), body: ansicht(t, c, datumKopf(t), ZAHLEN, ALLES) });
}
/** Viele Aufgaben ohne Termin: vier sind zu sehen, der Rest klappt auf. */
export function ohneTermin(k, mode) {
  const t = THEMES[k][mode], c = LC[mode];
  return board({ title: 'Aufgaben ohne Termin, gleich nach „Heute“', root: root(t), body: ansicht(t, c, datumKopf(t), [[0, 'Überfällig'], [1, 'Heute'], [12, 'In 7 Tagen']],
    [['Heute', 1, [E.plants]], ['Ohne Termin', 9, [E.bike, E.book, E.attic, E.tyres], weitere(t, 5)]]) });
}
export function bereich(act) {
  const t = act ? extra.arbeit.light : THEMES.marine.light, c = LC.light;
  const teile = act ? [['Überfällig', 1, [E.offer]], ['Heute', 2, [E.bill, E.meet]], ['Ohne Termin', 2, [E.files, E.course]]]
    : [['Überfällig', 1, [E.filter]], ['Heute', 2, [E.plants, E.school]], ['Ohne Termin', 2, [E.bike, E.book]]];
  return board({ title: act ? 'Arbeit' : 'Privat', root: root(t), body: ansicht(t, c, bereichKopf(t, act), [[1, 'Überfällig', true], [2, 'Heute'], [act ? 5 : 4, 'In 7 Tagen']], teile) });
}
const LISTS = [['Persönlich', 'per', 'heart', 4, ''], ['Haushalt', 'hau', 'house', 3, 'Erinnerungen'], ['Finanzen', 'fin', 'euro', 2, ''], ['Auto', 'aut', 'car', 1, ''], ['Familie', 'fam', 'people', 5, 'Kalender']];
/** Zeile einer Liste auf demselben Raster wie `row`: Symbolspalte 24, Titel und Wert auf denselben Kanten, 60 hoch. */
const listRow = (t, c, [n, col, i, v, link], last) => `<div style="display: flex; align-items: center; min-height: 60px; padding: 0 14px; gap: 12px"><span style="flex: none; width: 24px; display: grid; place-items: center">${col ? tile(t, c[col], i) : R(i, 23, t.accent, 2)}</span><span style="flex: 1 1 0; min-width: 0; display: flex; align-items: center; gap: 10px; min-height: 60px; border-bottom: ${last ? 0 : 1}px solid ${t.line}; box-sizing: border-box"><span style="flex: 1 1 0; min-width: 0"><span style="display: block; ${S(600, 16, 21)}; letter-spacing: -0.01em">${n}</span>${link ? `<span style="margin-top: 1px; display: flex; align-items: center; gap: 5px; ${S(450, 13, 17)}; color: ${t.ink2}">${R('sync', 13, t.ink2, 2)}${link}</span>` : ''}</span><span style="${S(560, 17, 21, num)}; color: ${t.ink2}">${v}</span></span></div>`;
const ZAHLEN = [[1, 'Überfällig', true], [2, 'Heute'], [4, 'In 7 Tagen']];
const ALLES = [['Überfällig', 1, [E.filter]], ['Heute', 2, [E.plants, E.school]], ['Ohne Termin', 3, [E.bike, E.book, E.attic]]];
const meineListen = (t, c) => sec(t, 'Meine Listen', LISTS.length) + card(t, LISTS.map((x, i) => listRow(t, c, x, i === LISTS.length - 1)).join(''));
/** Vier Kacheln wie in der Erinnerungen-App. Zusammen haben sie Umriss und Höhe (73) der Kennzahlen, als wäre deren Block geteilt. */
const kacheln = (t, top = 12) => `<div style="margin-top: ${top}px; height: 73px; display: grid; grid-template-columns: 1fr 1fr; grid-template-rows: 1fr 1fr; gap: 5px">${[['Heute', 2, 'sun', '14px 7px 7px 7px'], ['Überfällig', 1, 'warn', '7px 14px 7px 7px'], ['Ohne Termin', 3, 'tray', '7px 7px 7px 14px'], ['Alle Listen', 15, 'list', '7px 7px 14px 7px']].map(([n, v, i, r], j) => `<button style="${B} box-sizing: border-box; padding: 0 14px; border-radius: ${r}; text-align: left; background: ${j ? t.card : t.main}; display: flex; align-items: center; gap: 9px">${R(i, 18, j ? (i === 'warn' ? t.over : t.accent) : t.sand, 2)}<span style="flex: 1 1 0; ${S(560, 14.5, 18)}; color: ${j ? t.ink2 : t.onMain}; white-space: nowrap">${n}</span><span style="${S(700, 17, 20, num)}; color: ${j ? t.ink : t.onMain}">${v}</span></button>`).join('')}</div>`;
/** Andere Felder als unter „Alles“, aber gleich hoch: Beim Wechsel bleibt alles darunter an seinem Platz. */
export function listen(k, mode) {
  const t = THEMES[k][mode], c = LC[mode];
  return board({ title: `${NAMES[k]} - Listen, ${mode === 'light' ? 'hell' : 'dunkel'}`, root: root(t), body: `${status(t)}
${datumKopf(t)}
<div style="margin-top: 14px">${seg(t, ['Alles', 'Listen'], 1)}</div>
${kacheln(t)}
${meineListen(t, c)}
${hinweis(t, '2 Listen ausgeblendet')}
${entry(t)}${tabs(t, 0)}` });
}
/** Dauer und Kurve wie in der App (`SlideMotion`). */
const GLEITEN = '0.38s cubic-bezier(0.3, 0.4, 0.15, 1)';

/** Zum Ausprobieren: Beide Ansichten liegen nebeneinander. Umschalter und Inhalt gleiten gemeinsam zur Seite. */
export function wechsel(k, mode) {
  const t = THEMES[k][mode], c = LC[mode];
  const knopf = (n, x) => `<button onClick="{{ zeige${x} }}" style="${B} position: relative; flex: 1 1 0; height: 32px; border-radius: 8px; cursor: pointer; font: 600 14px/18px ${F.sans}; color: {{ farbe${x} }}; transition: color ${GLEITEN}">${n}</button>`;
  return board({ title: 'Alles und Listen zum Umschalten', root: root(t), body: `${status(t)}
${datumKopf(t)}
<div style="margin-top: 14px; position: relative; display: flex; padding: 3px; gap: 2px; border-radius: 11px; background: ${t.fill}"><span aria-hidden="true" style="position: absolute; left: 3px; top: 3px; width: calc(50% - 4px); height: 32px; border-radius: 8px; background: ${t.raised}; box-shadow: 0 1px 2px rgba(0,0,0,0.10); transform: {{ schub }}; transition: transform ${GLEITEN}"></span>${knopf('Alles', 'Alles')}${knopf('Listen', 'Listen')}</div>
<div style="margin: 12px -16px 0; overflow: hidden"><div style="display: flex; align-items: flex-start; transform: {{ seite }}; transition: transform ${GLEITEN}">${[
  sum(t, ZAHLEN, 0) + ALLES.map(([n, v, list]) => sec(t, n, v) + rows(t, c, list)).join(''),
  kacheln(t, 0) + meineListen(t, c),
].map((x) => `<div style="flex: 0 0 100%; box-sizing: border-box; padding: 0 16px">${x}</div>`).join('')}</div></div>
${entry(t)}${tabs(t, 0)}`, logik: `state = { ansicht: 'alles' };
renderVals() {
const alles = this.state.ansicht === 'alles';
return {
seite: alles ? 'translateX(0)' : 'translateX(-100%)',
schub: alles ? 'translateX(0)' : 'translateX(calc(100% + 2px))',
farbeAlles: alles ? '${t.ink}' : '${t.ink2}',
farbeListen: alles ? '${t.ink2}' : '${t.ink}',
zeigeAlles: () => this.setState({ ansicht: 'alles' }),
zeigeListen: () => this.setState({ ansicht: 'listen' })
};
}` });
}
const hinweis = (t, x) => `<div style="margin-top: 14px; display: flex; align-items: center; justify-content: center; gap: 7px; ${S(540, 13.5, 18)}; color: ${t.ink2}">${R('eyeoff', 16, t.ink2, 1.9)}${x}</div>`;
/** Eine Liste nach der anderen auf einer Seite. Lange Listen zeigen erst ihre nächsten fünf. */
export function alleListen(k, mode) {
  const t = THEMES[k][mode], c = LC[mode];
  const e = (n, m, col, i, d, ev) => ({ t: n, m, c: col, i, d, ev });
  return board({ title: 'Alle Listen auf einer Seite', root: root(t), body: `${status(t)}
<div style="display: flex; align-items: center; justify-content: space-between; height: 44px; ${S(540, 16.5, 22)}; color: ${t.accent}"><span style="display: flex; align-items: center; gap: 3px"><span style="transform: rotate(180deg)">${R('chev', 17, t.accent, 2.4)}</span>Übersicht</span>${more(t)}</div>
<h1 style="margin: 4px 0 0; ${S(720, 31, 36)}; letter-spacing: -0.025em">Alle Listen</h1>
${sec(t, 'Haushalt', 3)}${rows(t, c, [E.filter, E.plants, E.attic])}
${sec(t, 'Familie', 24)}${rows(t, c, [E.school, e('Heiligabend', 'Do., 24. Dez.', 'fam', 'gift', '2', true), e('Mittagessen bei Oma', 'Fr., 25. Dez., 12:30', 'fam', 'people', '3', true), e('Zahnarzt Lena', 'Mo., 28. Dez., 09:15', 'fam', 'heart', '6', true), e('Silvester', 'Do., 31. Dez.', 'fam', 'star', '9', true)], weitere(t, 19))}
${tabs(t, 0)}` });
}
// ---------- Einstellungen ----------
const schalter = (t, on) => `<span aria-hidden="true" style="flex: none; width: 48px; height: 29px; border-radius: 15px; background: ${on ? t.accent : t.fill}; padding: 2.5px; box-sizing: border-box; display: flex; justify-content: ${on ? 'flex-end' : 'flex-start'}"><span style="width: 24px; height: 24px; border-radius: 12px; background: ${on ? t.onAccent : '#FFFFFF'}; box-shadow: 0 1px 3px rgba(0,0,0,.18)"></span></span>`;
const pfeilR = (t) => `<svg aria-hidden="true" width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="${t.ink2}" stroke-width="2.4" stroke-linejoin="round" stroke-linecap="round" style="flex: none; display: block"><path d="M9 5.5L15.5 12L9 18.5"></path></svg>`;
const zeile = (t, { i, n, d, v, r, kachel }, last) => `<div style="display: flex; align-items: center; gap: 12px; padding: 0 14px">${kachel ?? (i ? `<span style="flex: none; width: 26px; display: grid; place-items: center">${R(i, 22, t.accent, 1.9)}</span>` : '')}<span style="flex: 1 1 0; min-width: 0; display: flex; align-items: center; gap: 12px; min-height: ${d ? 58 : 50}px; padding: 6px 0; border-bottom: ${last ? 0 : 1}px solid ${t.line}; box-sizing: border-box"><span style="flex: 1 1 0; min-width: 0"><span style="display: block; ${S(560, 16, 20)}">${n}</span>${d ? `<span style="display: block; ${S(450, 13, 17)}; color: ${t.ink2}">${d}</span>` : ''}</span>${v ? `<span style="${S(480, 15, 20, num)}; color: ${t.ink2}">${v}</span>` : ''}${r ?? pfeilR(t)}</span></div>`;
const gruppe = (t, list, top = 14) => `<div style="margin-top: ${top}px">${card(t, list.map((x, i) => zeile(t, x, i === list.length - 1)).join(''))}</div>`;
Q.palette = 'M12 3.5A8.5 8.5 0 0 0 12 20.5C13.6 20.5 14 19.3 13.4 18.2C12.8 17 13.6 15.8 15 15.8H17A3.5 3.5 0 0 0 20.5 12.3C20.5 7.4 16.7 3.5 12 3.5ZM7.8 11.5H7.81M10 7.8H10.01M14.2 7.8H14.21';
Q.folder = 'M4 7.5A1.8 1.8 0 0 1 5.8 5.7H9.6L11.6 8H18.2A1.8 1.8 0 0 1 20 9.8V16.7A1.8 1.8 0 0 1 18.2 18.5H5.8A1.8 1.8 0 0 1 4 16.7Z';
Q.bell = 'M6 16.5V11A6 6 0 0 1 18 11V16.5L19.5 18.5H4.5ZM10 21.3H14';
Q.disk = 'M5 6.5C5 5 8 4 12 4S19 5 19 6.5V17.5C19 19 16 20 12 20S5 19 5 17.5ZM5 6.5C5 8 8 9 12 9S19 8 19 6.5M5 12C5 13.5 8 14.5 12 14.5S19 13.5 19 12';
Q.globe = 'M12 20.5A8.5 8.5 0 1 0 12 3.5A8.5 8.5 0 0 0 12 20.5ZM3.8 12H20.2M12 3.5C9.5 6 8.6 9 8.6 12S9.5 18 12 20.5C14.5 18 15.4 15 15.4 12S14.5 6 12 3.5';
Q.info = 'M12 20.5A8.5 8.5 0 1 0 12 3.5A8.5 8.5 0 0 0 12 20.5ZM12 11V16.5M12 7.8V7.9';
const unter = (t, titel, rechts = '', zurueck = 'Zurück') => `${status(t)}<div style="position: relative; height: 44px; display: flex; align-items: center; justify-content: center; ${S(640, 17, 22)}"><span style="position: absolute; left: -2px; display: flex; align-items: center; ${S(500, 16, 22)}; color: ${t.accent}"><svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="${t.accent}" stroke-width="2.6" stroke-linejoin="round" stroke-linecap="round" style="display: block"><path d="M15 5.5L8.5 12L15 18.5"></path></svg>${zurueck}</span>${titel}<span style="position: absolute; right: 2px">${rechts}</span></div>`;
const klein = (t, x, top = 8) => `<p style="margin: ${top}px 4px 0; ${S(450, 13, 18)}; color: ${t.ink2}">${x}</p>`;
/** Hauptseite: sieben Punkte, jedes Thema nur einmal. */
export function einstellungenStart(k, mode) {
  const t = THEMES[k][mode];
  return board({ title: 'Einstellungen', root: root(t), body: `${status(t)}
${head(t, 'Einstellungen', '&nbsp;', '')}
${gruppe(t, [{ i: 'palette', n: 'Darstellung', d: 'Farbthema, Schreibfeld, Startansicht' }, { i: 'sync', n: 'Kalender und Erinnerungen', d: 'Automatisch verbunden' }, { i: 'folder', n: 'Listen', d: 'Ein- und ausblenden, Privat und Arbeit' }, { i: 'bell', n: 'Mitteilungen' }], 18)}
${gruppe(t, [{ i: 'disk', n: 'Daten und Sicherung', d: 'Sicherung, Import, zuletzt Gelöschtes' }, { i: 'globe', n: 'Sprache', v: 'Deutsch' }], 16)}
${gruppe(t, [{ i: 'info', n: 'Hilfe und Info', d: 'Einführung, Widgets, Datenschutz' }], 16)}
${tabs(t, 3)}` });
}
/** Alle Listen auf einer Seite: Schalter blendet aus, Antippen bearbeitet. Öffnet sich auch über das Filter-Symbol. */
export function ausblenden(k, mode) {
  const t = THEMES[k][mode], c = LC[mode];
  const l = (n, col, i, v, on) => ({ kachel: tile(t, c[col], i, 28), n: on ? n : `<span style="color: ${t.ink2}">${n}</span>`, v: typeof v === 'number' ? v : `<span style="${S(460, 13, 18)}">${v}</span>`, r: schalter(t, on) });
  const kopf = (n, r) => `<h2 style="margin: 0; padding: 14px 4px 7px; display: flex; justify-content: space-between; ${S(620, 14, 18)}; color: ${t.ink2}"><span>${n}</span><span style="font-weight: 540; color: ${t.accent}">${r ?? ''}</span></h2>`;
  return board({ title: 'Listen: bearbeiten, ein- und ausblenden', root: root(t), body: `${unter(t, 'Listen', R('plus', 23, t.accent, 2.2))}
${gruppe(t, [{ n: 'Ereignisse in der Übersicht', d: 'Aus: Sie stehen nur im Kalender', r: schalter(t, true) }], 8)}
${kopf('Kalender', 'Alle aus')}${gruppe(t, [l('Familie', 'fam', 'people', 24, true), l('Arbeit', 'arb', 'list', 86, false), l('Geburtstage', 'per', 'calendar', 'nur im Kalender', true)], 0)}
${kopf('Erinnerungen', 'Alle aus')}${gruppe(t, [l('Haushalt', 'hau', 'house', 3, true), l('Einkauf', 'fin', 'drop', 7, true)], 0)}
${kopf('Eigene Listen')}${gruppe(t, [l('Persönlich', 'per', 'heart', 4, true)], 0)}
${klein(t, 'Antippen bearbeitet eine Liste, der Schalter blendet sie aus. Ausgeblendetes fehlt in der ganzen App, in Widgets und in der Zahl am App-Symbol. Nur die Suche findet es weiterhin.')}
${gruppe(t, [{ n: 'Privat und Arbeit trennen', d: 'Umschalter oben in der Übersicht', r: schalter(t, false) }], 12)}
${tabs(t, 3)}` });
}
/** Verbindung mit iOS: ein Schalter. Einzelnes trennen steht auf einer eigenen Seite. */
export function einstellungenKalender(k, mode) {
  const t = THEMES[k][mode];
  return board({ title: 'Kalender und Erinnerungen', root: root(t), body: `${unter(t, 'Kalender und Erinnerungen', '', '')}
${gruppe(t, [{ n: 'Automatisch verbinden', d: 'Immer auf demselben Stand, in beide Richtungen', r: schalter(t, true) }], 8)}
${klein(t, 'Deine Aufgaben stehen auch in Erinnerungen und deine Ereignisse im Kalender, jeweils unter „Taskpilot“. Neue Termine und Erinnerungen von dort erscheinen hier von selbst.')}
${gruppe(t, [{ n: 'Zuletzt abgeglichen', d: 'Heute, 09:38', r: `<span style="${S(560, 15, 20)}; color: ${t.accent}">Jetzt abgleichen</span>` }], 18)}
${klein(t, 'Aktualisiert wird von selbst: beim Öffnen, bei jeder Änderung und von Zeit zu Zeit im Hintergrund.')}
${gruppe(t, [{ n: 'Zeitraum', v: '6 Monate voraus' }, { n: 'Einzelne Kalender trennen', d: 'Selten nötig, zum Ausblenden reicht „Listen“' }], 18)}
${klein(t, 'Der Zeitraum gilt für übernommene Termine und für die Tage im Kalender. Abgelaufene Termine aus anderen Kalendern verschwinden am nächsten Tag aus Taskpilot, im Kalender bleiben sie stehen.')}
${tabs(t, 3)}` });
}
/** Zeile der Tagesliste: Uhrzeit, Balken in der Farbe der Liste, Titel. Aufgaben mit Kreis zum Abhaken. */
const termin = (t, c, { a, b, n, s, col, task, cal }, last) => `<div style="display: flex; align-items: center; gap: 12px; padding: 0 14px"><span style="flex: none; width: 44px; text-align: right; ${S(600, 14, 18, num)}">${a}${b ? `<span style="display: block; ${S(450, 12.5, 16, num)}; color: ${t.ink2}">${b}</span>` : ''}</span><span style="flex: none; width: 4px; height: 34px; border-radius: 2px; background: ${c[col]}"></span><span style="flex: 1 1 0; min-width: 0; min-height: 56px; display: flex; align-items: center; justify-content: space-between; gap: 10px; border-bottom: ${last ? 0 : 1}px solid ${t.line}; box-sizing: border-box"><span style="min-width: 0"><span style="display: block; ${S(600, 16, 20)}">${n}</span><span style="display: flex; align-items: center; gap: 5px; ${S(450, 13, 17)}; color: ${t.ink2}; white-space: nowrap; overflow: hidden">${cal ? R('calendar', 13, t.ink2, 2) : ''}<span style="overflow: hidden; text-overflow: ellipsis">${s}</span></span></span>${task ? ring(t, c[col]) : ''}</span></div>`;
const tage = (t, c, list) => list.map(([tag, rest, zeilen]) => sec(t, tag, rest) + card(t, zeilen.map((z, i) => termin(t, c, z, i === zeilen.length - 1)).join(''))).join('\n');
const F1 = { a: '17:00', b: '19:30', n: 'Weihnachtsfeier Schule', s: 'Familie · Aula', col: 'fam', cal: true };
const Z1 = { a: '10:30', b: '11:15', n: 'Zahnarzt', s: 'Familie · Praxis Dr. Sommer', col: 'fam', cal: true };
const H1 = { a: 'ganzt.', n: 'Heiligabend', s: 'Familie', col: 'fam', cal: true };
const kalKopf = (t, act) => `${status(t)}
${head(t, 'Kalender', act ? '&nbsp;' : `<button style="${B} ${S(620, 15, 17)}; color: ${t.accent}">Heute</button>`, roundBtn(t, 'filter', 'Ein- und ausblenden') + roundBtn(t, 'plus', 'Neuer Eintrag'))}
<div style="margin-top: 14px">${seg(t, ['Monat', 'Liste'], act)}</div>`;
/** Monat: Unter dem Raster laufen die Tage ab der Auswahl weiter, bis zum Ende des eingestellten Zeitraums. */
export function kalender(k, mode) {
  const t = THEMES[k][mode], c = LC[mode];
  const dots = { 19: ['hau'], 22: ['hau', 'fam'], 23: ['fam'], 24: ['fam'], 26: ['per', 'fam'], 27: ['fam'], 28: ['fam', 'fin'], 29: ['hau'], 31: ['per'] };
  const first = 1; // 1. Dezember 2026 ist ein Dienstag
  const cells = Array.from({ length: 35 }, (_, i) => { const d = i - first + 1; const inM = d >= 1 && d <= 31; const lab = inM ? d : d < 1 ? 30 + d : d - 31; const today = d === 22; return `<button style="${B} height: 43px; display: flex; flex-direction: column; align-items: center; gap: 2px"><span style="width: 32px; height: 32px; border-radius: 10px; display: grid; place-items: center; background: ${today ? t.main : 'transparent'}; color: ${today ? t.onMain : inM ? t.ink : t.ink2}; opacity: ${inM ? 1 : 0.55}; ${S(today ? 700 : 500, 16, 20, num)}">${lab}</span><span style="display: flex; gap: 3px; height: 5px">${(inM && dots[d] || []).map((x) => `<span style="width: 5px; height: 5px; border-radius: 3px; background: ${c[x]}"></span>`).join('')}</span></button>`; }).join('');
  const pf = (p, label) => `<button aria-label="${label}" style="${B} width: 44px; height: 36px; display: grid; place-items: center"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="${t.accent}" stroke-width="2.6" stroke-linejoin="round" stroke-linecap="round" style="display: block"><path d="${p}"></path></svg></button>`;
  return board({ title: 'Kalender, Monat mit den weiteren Tagen', root: root(t), body: `${kalKopf(t, 0)}
<div style="margin-top: 12px">${card(t, `<div style="padding: 6px 8px 5px"><div style="display: flex; align-items: center; padding-left: 9px"><span style="flex: 1 1 0; ${S(640, 16.5, 21)}">Dezember 2026</span>${pf('M15 5.5L8.5 12L15 18.5', 'Vorheriger Monat')}${pf('M9 5.5L15.5 12L9 18.5', 'Nächster Monat')}</div><div style="margin-top: 2px; display: grid; grid-template-columns: repeat(7, 1fr); ${S(600, 12, 16)}; color: ${t.ink2}; text-align: center; padding-bottom: 4px">${['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'].map((d) => `<span>${d}</span>`).join('')}</div><div style="display: grid; grid-template-columns: repeat(7, 1fr)">${cells}</div></div>`)}</div>
${tage(t, c, [['Dienstag, 22. Dezember', 'Heute', [{ a: 'ganzt.', n: 'Pflanzen gießen', s: 'Haushalt · wöchentlich', col: 'hau', task: true }, F1]], ['Mittwoch, 23. Dezember', 'Morgen', [Z1]], ['Donnerstag, 24. Dezember', 'In 2 Tagen', [H1]]])}
${tabs(t, 1)}` });
}
/** Liste: nur Termine, alle kommenden untereinander. Mehrtägiges steht einmal da. */
export function kalenderListe(k, mode) {
  const t = THEMES[k][mode], c = LC[mode];
  return board({ title: 'Kalender, Liste mit allen kommenden Terminen', root: root(t), body: `${kalKopf(t, 1)}
<div style="height: 0"></div>
${tage(t, c, [['Dienstag, 22. Dezember', 'Heute', [F1]], ['Mittwoch, 23. Dezember', 'Morgen', [Z1]], ['Donnerstag, 24. Dezember', 'In 2 Tagen', [H1]], ['Samstag, 26. Dezember', 'In 4 Tagen', [{ a: 'ganzt.', n: 'Besuch in Hamburg', s: 'bis Mo., 28. Dez. · Familie', col: 'fam', cal: true }]], ['Donnerstag, 31. Dezember', 'In 9 Tagen', [{ a: '20:00', b: '22:30', n: 'Konzert Stadthalle', s: 'Persönlich', col: 'per' }]], ['Mittwoch, 6. Januar 2027', 'In 15 Tagen', [{ a: '19:00', b: '20:30', n: 'Elternabend', s: 'Familie · Raum 204', col: 'fam', cal: true }]]])}
${tabs(t, 1)}` });
}
export function statistik(k, mode) {
  const t = THEMES[k][mode], c = LC[mode];
  const max = 3, H = 92;
  const bars = WEEKS.map(([w, v], i) => `<div style="flex: 1 1 0; display: flex; flex-direction: column; align-items: center; gap: 5px"><span style="height: 15px; ${S(600, 12, 15, num)}; color: ${i === 0 ? t.accent : t.ink2}">${v}</span><span style="width: 100%; max-width: 26px; height: ${(v / max) * H}px; border-radius: 6px 6px 2px 2px; background: ${i === 0 ? t.accent : t.soft}"></span><span style="height: 15px; ${S(500, 11.5, 15, num)}; color: ${i === 0 ? t.ink : t.ink2}">${i % 2 === 0 ? w : ''}</span></div>`).join('');
  const big = (v, u, n) => `<div style="flex: 1 1 0; padding: 13px 14px; border-radius: 14px; background: ${t.card}"><div style="${S(700, 26, 30, num)}">${v}<span style="${S(550, 14, 18)}; color: ${t.ink2}"> ${u}</span></div><div style="margin-top: 2px; ${S(500, 13, 17)}; color: ${t.ink2}">${n}</div></div>`;
  const ln = (n, v, col, w) => `<div style="display: grid; grid-template-columns: 92px 1fr 24px; align-items: center; gap: 10px; height: 30px"><span style="${S(550, 14, 18)}">${n}</span><span style="height: 8px; border-radius: 4px; background: ${t.fill}; overflow: hidden"><span style="display: block; height: 8px; width: ${w}%; border-radius: 4px; background: ${c[col]}"></span></span><span style="text-align: right; ${S(600, 14, 18, num)}; color: ${t.ink2}">${v}</span></div>`;
  return board({ title: `${NAMES[k]} - Statistik, ${mode === 'light' ? 'hell' : 'dunkel'}`, root: root(t), body: `${status(t)}
${head(t, 'Statistik', 'Letzte 30 Tage', '')}
<div style="margin-top: 14px">${seg(t, ['Woche', 'Monat', 'Jahr'], 1)}</div>
<div style="margin-top: 12px; display: flex; align-items: center; gap: 16px; padding: 16px; border-radius: 14px; background: ${t.main}; color: ${t.onMain}">
  <svg width="86" height="86" viewBox="0 0 86 86" style="flex: none" role="img" aria-label="86 Prozent pünktlich"><circle cx="43" cy="43" r="36" fill="none" stroke="${t.main2}" stroke-width="9"></circle><circle cx="43" cy="43" r="36" fill="none" stroke="${t.sand}" stroke-width="9" stroke-linecap="round" stroke-dasharray="${(0.86 * 226.2).toFixed(1)} 226.2" transform="rotate(-90 43 43)"></circle><text x="43" y="50" text-anchor="middle" fill="${t.onMain}" style="${S(700, 21, 24, num)}">86 %</text></svg>
  <div><div style="${S(680, 19, 24)}">Pünktlich erledigt</div><div style="margin-top: 3px; ${S(480, 14, 19)}; opacity: 0.88">24 von 28 Aufgaben. Das sind 6 Prozent mehr als im Monat davor.</div></div>
</div>
<div style="display: flex; gap: 10px; margin-top: 10px">${big('28', '', 'Erledigt')}${big('6', 'Tage', 'Serie ohne Verspätung')}</div>
${sec(t, 'Was kommt in den nächsten Wochen?', '')}
${card(t, `<div style="padding: 14px 14px 10px"><div style="display: flex; align-items: flex-end; gap: 7px; height: 132px">${bars}</div></div>`)}
${sec(t, 'Offen nach Liste', '15')}
${card(t, `<div style="padding: 9px 14px">${ln('Familie', 5, 'fam', 100)}${ln('Persönlich', 4, 'per', 80)}${ln('Haushalt', 3, 'hau', 60)}${ln('Finanzen', 2, 'fin', 40)}</div>`)}
${tabs(t, 2)}` });
}
export function einstellungen(k, mode) {
  const t = THEMES[k][mode];
  const tog = (on) => `<span aria-hidden="true" style="flex: none; width: 48px; height: 29px; border-radius: 15px; background: ${on ? t.accent : t.fill}; padding: 2.5px; box-sizing: border-box; display: flex; justify-content: ${on ? 'flex-end' : 'flex-start'}"><span style="width: 24px; height: 24px; border-radius: 12px; background: ${on ? t.onAccent : t.card}"></span></span>`;
  const line = (n, s, r, last) => `<button style="${B} width: 100%; text-align: left; padding: 0 14px; display: block"><span style="min-height: 52px; padding: 7px 0; box-sizing: border-box; display: flex; align-items: center; justify-content: space-between; gap: 14px; border-bottom: ${last ? 0 : 1}px solid ${t.line}"><span><span style="display: block; ${S(560, 16, 20)}">${n}</span>${s ? `<span style="display: block; ${S(450, 13, 17)}; color: ${t.ink2}">${s}</span>` : ''}</span>${r}</span></button>`;
  const v = (x) => `<span style="display: flex; align-items: center; gap: 5px; ${S(500, 15, 20)}; color: ${t.ink2}">${x}${R('chev', 13, t.ink2, 2.2)}</span>`;
  return board({ title: `Einstellungen - Darstellung, ${mode === 'light' ? 'hell' : 'dunkel'}`, root: root(t), body: `${status(t)}
${head(t, 'Darstellung', 'Einstellungen', '')}
${sec(t, 'Farbthema', NAMES[k])}
${card(t, `<div style="display: grid; grid-template-columns: repeat(4, 1fr); gap: 14px 8px; padding: 14px 10px 12px">${IDS.map((x) => { const q = THEMES[x][mode], on = x === k; return `<button style="${B} display: flex; flex-direction: column; align-items: center; gap: 6px"><span style="width: 56px; height: 56px; box-sizing: border-box; padding: 3px; border-radius: 17px; border: 2.5px solid ${on ? t.accent : 'transparent'}"><span style="position: relative; display: block; width: 100%; height: 100%; border-radius: 11px; background: ${THEMES[x].light.main}"><span style="position: absolute; right: 8px; bottom: 8px; width: 12px; height: 12px; border-radius: 50%; background: ${q.sand}"></span></span></span><span style="${S(on ? 650 : 500, 12.5, 16)}; color: ${on ? t.ink : t.ink2}">${NAMES[x]}</span></button>`; }).join('')}</div>`)}
${sec(t, 'App-Symbol', '')}
${card(t, `<div style="display: grid; grid-template-columns: repeat(3, 1fr); padding: 14px 10px 12px">${[['treppe', 'Treppe'], ['haken', 'Uhr'], ['hannah', 'Schlange']].map(([x, n], i) => `<button style="${B} display: flex; flex-direction: column; align-items: center; gap: 6px"><span style="padding: 3px; border-radius: 18px; border: 2.5px solid ${i ? 'transparent' : t.accent}">${app(x, k, mode, 56)}</span><span style="${S(i ? 500 : 650, 12.5, 16)}; color: ${i ? t.ink2 : t.ink}">${n}</span></button>`).join('')}</div><div style="border-top: 1px solid ${t.line}">` + line('In den Farben des Themas', '', tog(true), true) + '</div>')}
${sec(t, 'Hell oder dunkel', '')}${seg(t, ['System', 'Hell', 'Dunkel'], mode === 'light' ? 1 : 2, 40)}
${sec(t, 'Schreibfeld', '')}
${card(t, line('Beim Öffnen sofort zeigen', 'Lostippen oder das Feld wegwischen', tog(false)) + line('Nach dem Hinzufügen', '', v('Schließen'), true))}
${sec(t, 'Übersicht', '')}
${card(t, line('Startansicht', '', v('Alles')) + line('Zeitangabe', '', v('In Tagen'), true))}
${tabs(t, 3)}` });
}

export { R, B, S, num, card, sec, sum, gruppe, unter, klein, schalter, root, head, entry, datumKopf, bereichKopf, ring, tile, rows, roundBtn };
