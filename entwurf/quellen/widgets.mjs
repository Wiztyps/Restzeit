// Widgets, dritte Fassung: ruhig und sachlich. Keine Bilder, keine Symbolkacheln, eine Signalfarbe.
// Die Zeit läuft auf einer Skala ab: ein Strich je Tag, vergangene Striche verblassen.
import { F, board } from './lib.mjs';
import { THEMES, NAMES } from './themes.mjs';
import { LC, tabs } from './std.mjs';
import { app } from './icons3.mjs';
const S = (w, s, l, x = '') => `font: ${w} ${s}px/${l}px ${F.sans}; ${x}`;
const num = 'font-variant-numeric: tabular-nums;';
const cut = 'white-space: nowrap; overflow: hidden; text-overflow: ellipsis;';
const mix = (hex, a) => { const v = [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16)); return `rgba(${v.join(', ')}, ${a})`; };
export const frame = (t, w, h, inner, bg, pad = 16) => `<div style="width: ${w}px; height: ${h}px; box-sizing: border-box; border-radius: 24px; padding: ${pad}px; background: ${bg ?? t.card}; color: ${t.ink}; overflow: hidden; position: relative">${inner}</div>`;

/** Skala: n Striche, davon `left` übrig. Jeder 7. Strich vom Termin aus ist länger (Woche). */
export function skala(w, h, n, left, on, off, now) {
  const p = w / n, b = Math.min(2, p * 0.5);
  let s = '';
  for (let i = 0; i < n; i++) {
    const rest = n - i, lit = rest <= left, week = (rest - 1) % 7 === 0, hh = week ? h : h * 0.62;
    s += `<rect x="${(i * p + (p - b) * (i / Math.max(1, n - 1))).toFixed(2)}" y="${(h - hh).toFixed(2)}" width="${b.toFixed(2)}" height="${hh.toFixed(2)}" rx="${(b / 2).toFixed(2)}" fill="${lit ? (rest === left && now ? now : on) : off}"></rect>`;
  }
  return `<svg aria-hidden="true" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" style="display: block">${s}</svg>`;
}
const big = (v, u, size, c, c2, us = 15) => `<span style="${S(640, size, size * 1.02, num)}; letter-spacing: -0.035em; color: ${c}">${v}</span><span style="margin-left: 5px; ${S(560, us, us * 1.3)}; color: ${c2}">${u}</span>`;

// ---------- Ablaufende Zeit ----------
export const zeitS = (t, bg = t.main) => frame(t, 158, 158, `
<div style="${S(620, 14, 18)}; color: ${t.onMain}; ${cut}">Urlaub am Meer</div>
<div style="${S(460, 12, 16)}; color: ${mix(t.onMain, 0.72)}">So., 3. Jan., 18:20</div>
<div style="position: absolute; left: 16px; right: 16px; bottom: 16px">
  <div style="display: flex; align-items: baseline">${big('12', 'Tage', 44, t.onMain, mix(t.onMain, 0.78))}</div>
  <div style="margin-top: -1px; ${S(520, 14, 18, num)}; color: ${mix(t.onMain, 0.88)}">08:38:43</div>
  <div style="margin-top: 9px">${skala(126, 15, 39, 12, t.onMain, mix(t.onMain, 0.26), t.sand)}</div>
</div>`, bg);
export const zeitM = (t, bg = t.main) => frame(t, 338, 158, `
<div style="display: flex; justify-content: space-between; align-items: baseline; gap: 12px"><span style="${S(620, 16, 20)}; color: ${t.onMain}; ${cut}">Urlaub am Meer</span><span style="flex: none; ${S(460, 13, 18)}; color: ${mix(t.onMain, 0.72)}">So., 3. Jan., 18:20</span></div>
<div style="position: absolute; left: 16px; right: 16px; bottom: 16px">
  <div style="display: flex; align-items: baseline; justify-content: space-between"><span style="display: flex; align-items: baseline">${big('12', 'Tage', 50, t.onMain, mix(t.onMain, 0.78), 16)}</span><span style="${S(540, 24, 30, num)}; letter-spacing: -0.01em; color: ${t.onMain}">08:38:43</span></div>
  <div style="margin-top: 10px">${skala(306, 18, 39, 12, t.onMain, mix(t.onMain, 0.26), t.sand)}</div>
</div>`, bg);
/** Letzter Tag: Die Uhr ist die Hauptsache, die Striche zählen Stunden. */
export const zeitEnde = (t, bg = t.main) => frame(t, 158, 158, `
<div style="${S(620, 14, 18)}; color: ${t.onMain}; ${cut}">Abgabe Entwurf</div>
<div style="${S(460, 12, 16)}; color: ${mix(t.onMain, 0.72)}">Heute, 18:20</div>
<div style="position: absolute; left: 16px; right: 16px; bottom: 16px">
  <div style="${S(620, 29, 38, num)}; letter-spacing: -0.03em; color: ${t.onMain}">08:38:43</div>
  <div style="margin-top: 14px">${stunden(126, 15, 9, t.onMain, mix(t.onMain, 0.26), t.sand)}</div>
</div>`, bg);
const stunden = (w, h, left, on, off, now) => { const n = 24, b = 2, p = (w - b) / (n - 1); return `<svg aria-hidden="true" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" style="display: block">${Array.from({ length: n }, (_, i) => { const d = n - 1 - i, hh = d % 6 === 0 ? h : h * 0.62; return `<rect x="${(i * p).toFixed(2)}" y="${(h - hh).toFixed(2)}" width="${b}" height="${hh.toFixed(2)}" rx="1" fill="${d >= left ? off : d === left - 1 ? now : on}"></rect>`; }).join('')}</svg>`; };
/** Raster: jede Zeile eine Woche, jedes Feld ein Tag. */
export function raster(t, w, rows, c) {
  const g = 4, cw = (w - 6 * g) / 7, ch = 24; let s = '';
  const start = 2, today = 29, due = 41; // Mi., 25. Nov. bis So., 3. Jan.
  const day = (i) => { const d = new Date(2026, 10, 23 + i); return d.getDate(); };
  for (let i = 0; i < rows * 7; i++) {
    const x = (i % 7) * (cw + g), y = Math.floor(i / 7) * (ch + g);
    const inside = i >= start && i <= due;
    const st = i === due ? 'due' : i === today ? 'today' : i > today && inside ? 'left' : inside ? 'gone' : 'none';
    const f = { due: c.due, today: 'none', left: c.left, gone: c.gone, none: 'none' }[st];
    if (st !== 'none') s += `<rect x="${x.toFixed(1)}" y="${y}" width="${cw.toFixed(1)}" height="${ch}" rx="5" fill="${f}" ${st === 'today' ? `stroke="${c.now}" stroke-width="1.5"` : ''}></rect>`;
    s += `<text x="${(x + cw / 2).toFixed(1)}" y="${y + 16.3}" text-anchor="middle" fill="${st === 'due' ? c.onDue : st === 'gone' || st === 'none' ? c.dim : c.text}" opacity="${st === 'none' ? 0.6 : 1}" style="${S(st === 'due' || st === 'today' ? 700 : 520, 12, 14, num)}">${day(i)}</text>`;
  }
  return `<svg aria-hidden="true" width="${w}" height="${rows * ch + (rows - 1) * g}" viewBox="0 0 ${w} ${rows * ch + (rows - 1) * g}" style="display: block">${s}</svg>`;
}
export const zeitL = (t, bg = t.main) => frame(t, 338, 354, `
<div style="display: flex; justify-content: space-between; align-items: baseline; gap: 12px"><span style="${S(620, 17, 21)}; color: ${t.onMain}; ${cut}">Urlaub am Meer</span><span style="flex: none; ${S(460, 13, 18)}; color: ${mix(t.onMain, 0.72)}">So., 3. Jan., 18:20</span></div>
<div style="margin-top: 10px; display: flex; align-items: baseline; justify-content: space-between"><span style="display: flex; align-items: baseline">${big('12', 'Tage', 56, t.onMain, mix(t.onMain, 0.78), 17)}</span><span style="${S(540, 26, 32, num)}; letter-spacing: -0.01em; color: ${t.onMain}">08:38:43</span></div>
<div style="position: absolute; left: 16px; right: 16px; bottom: 16px">
  <div style="display: grid; grid-template-columns: repeat(7, 1fr); text-align: center; ${S(560, 11, 14)}; color: ${mix(t.onMain, 0.62)}; padding-bottom: 6px">${['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'].map((x) => `<span>${x}</span>`).join('')}</div>
  ${raster(t, 306, 6, { now: t.signal ?? t.sand, left: mix(t.onMain, 0.24), gone: 'none', due: t.onMain, onDue: t.main, text: t.onMain, dim: mix(t.onMain, 0.42) })}
</div>`, bg);

// ---------- Listen ----------
const W = [
  // Titel, Tag, Uhrzeit, wie lange noch, Einheit, Liste, Ereignis
  ['Überfällig', [['Wasserfilter wechseln', '19. Dez.', '', '−3', 'Tage', 'hau', 0]]],
  ['Heute', [['Pflanzen gießen', 'Di. 22.', '', 'Heute', '', 'hau', 0], ['Weihnachtsfeier Schule', '', '17:00', 'Heute', '', 'fam', 1]]],
  ['Ohne Termin', [['Fahrrad zur Werkstatt', '-', '', '', '', 'per', 0]]],
  ['Diese Woche', [['Zahnarzt', '', '10:30', 'Morgen', '', 'fam', 1], ['Heiligabend', 'Do. 24.', '', '2', 'Tage', 'fam', 1], ['Paket abholen', 'Sa. 26.', '14:00', '4', 'Tage', 'per', 0]]],
  ['Später', [['Konzert Stadthalle', '31. Dez.', '20:00', '9', 'Tage', 'per', 1]]]
];
const mark = (c, ev, h = 16) => ev ? `<span style="flex: none; width: 16px; display: grid; place-items: center"><span style="width: 3.5px; height: ${h}px; border-radius: 2px; background: ${c}"></span></span>` : `<span style="flex: none; width: 16px; height: 16px; box-sizing: border-box; border-radius: 50%; border: 1.5px solid ${c}"></span>`;
const value = (t, d, v, u, s = 14) => { const c = v.startsWith('−') ? t.over : v === 'Heute' ? t.accent : t.ink; return `<span style="${S(620, s, 18, num)}; color: ${c}">${v}</span>${u ? `<span style="margin-left: 3px; ${S(460, s - 2, 18)}; color: ${v.startsWith('−') ? t.over : t.ink2}">${u}</span>` : ''}`; };
// Tag grau, Uhrzeit dunkel. Hat ein Eintrag beides, steht die Uhrzeit unter dem Tag; die Spalte bleibt gleich breit.
const wann = (t, d, z, v) => { const o = v.startsWith('−'), zwei = d && z, a = zwei ? [11.5, 12.5] : [12.5, 18]; return `${d ? `<span style="display: block; ${S(480, ...a, num)}; color: ${o ? t.over : t.ink2}">${d}</span>` : ''}${z ? `<span style="display: block; ${S(560, ...a, num)}; color: ${o ? t.over : t.ink}">${z}</span>` : ''}`; };
const line = (t, c, [n, d, z, v, u, col, ev], h) => `<div style="display: flex; align-items: center; height: ${h}px"><span style="flex: none; width: 58px">${wann(t, d, z, v)}</span>${mark(c[col], ev)}<span style="flex: 1 1 0; min-width: 0; margin-left: 9px; ${S(540, 14, 18)}; letter-spacing: -0.005em; ${cut}">${n}</span><span style="flex: none; margin-left: 10px; white-space: nowrap">${value(t, d, v, u)}</span></div>`;
const kopf = (t, n, r, s = 14) => `<div style="display: flex; align-items: baseline; justify-content: space-between"><span style="${S(660, s, 18)}; letter-spacing: -0.01em">${n}</span><span style="${S(480, 12.5, 18, num)}; color: ${t.ink2}">${r}</span></div>`;
const flat = W.flatMap(([, l]) => l);
const nur = (...namen) => namen.map((n) => flat.find((e) => e[0].startsWith(n)));
export const listeL = (t, c) => frame(t, 338, 354, `${kopf(t, 'Anstehend', 'Di., 22. Dezember', 15)}${W.map(([n, l], i) => `<div style="margin-top: ${i ? 6 : 8}px; padding-top: ${i ? 6 : 7}px; border-top: 1px solid ${t.line}">${l.map((e) => line(t, c, e, 29)).join('')}</div>`).join('')}`);
export const listeM = (t, c) => frame(t, 338, 158, `${kopf(t, 'Ereignisse', '7 offen')}<div style="margin-top: 6px; padding-top: 5px; border-top: 1px solid ${t.line}">${nur('Weihnachtsfeier', 'Zahnarzt', 'Heiligabend', 'Konzert').map((e) => line(t, c, e, 24)).join('')}</div>`, null, 15);
export const listeS = (t, c) => frame(t, 158, 158, `${kopf(t, 'Persönlich', '3')}<div style="margin-top: 6px; padding-top: 3px; border-top: 1px solid ${t.line}">${nur('Fahrrad', 'Paket', 'Konzert').map(([n, d, z, v, u, col, ev]) => `<div style="display: flex; align-items: center; gap: 8px; height: 34px"><span style="flex: none; width: 3px; height: 26px; border-radius: 1.5px; background: ${c[col]}"></span><span style="min-width: 0"><span style="display: block; ${S(540, 12.5, 15)}; ${cut}">${n}</span><span style="display: block; ${S(460, 11.5, 15, num)}; color: ${v.startsWith('−') ? t.over : v === 'Heute' ? t.accent : t.ink2}">${v.startsWith('−') ? '3 Tage überfällig' : !v ? 'Ohne Termin' : (/^\d/.test(v) ? `In ${v} ${u}n` : v) + (z ? `, ${z}` : '')}</span></span></div>`).join('')}</div>`, null, 15);

// ---------- Ein Eintrag, Zahlen ----------
export const countS = (t, c) => frame(t, 158, 158, `
<div style="display: flex; align-items: center; gap: 7px"><span style="width: 18px; height: 18px; box-sizing: border-box; border-radius: 50%; border: 1.6px solid ${c.fin}"></span><span style="${S(500, 12, 16)}; color: ${t.ink2}">Finanzen</span></div>
<div style="margin-top: 7px; ${S(620, 15, 19)}; letter-spacing: -0.01em">Steuererklärung</div>
<div style="position: absolute; left: 16px; right: 16px; bottom: 15px"><div style="display: flex; align-items: baseline">${big('9', 'Tage', 40, t.ink, t.ink2, 14)}</div><div style="${S(470, 12.5, 16)}; color: ${t.ink2}">Do., 31. Dezember</div></div>`);
export const countM = (t, c) => frame(t, 338, 158, `
<div style="display: flex; align-items: flex-start; gap: 11px"><span style="flex: none; margin-top: 1px; width: 20px; height: 20px; box-sizing: border-box; border-radius: 50%; border: 1.6px solid ${c.fin}"></span><span style="flex: 1 1 0"><span style="display: block; ${S(620, 16, 21)}; letter-spacing: -0.01em">Steuererklärung abgeben</span><span style="display: block; ${S(460, 13, 17)}; color: ${t.ink2}">Finanzen, jährlich</span></span></div>
<div style="position: absolute; left: 16px; right: 16px; bottom: 16px"><div style="display: flex; align-items: baseline; justify-content: space-between"><span style="display: flex; align-items: baseline">${big('9', 'Tage', 44, t.ink, t.ink2, 16)}</span><span style="${S(480, 13.5, 18)}; color: ${t.ink2}">Do., 31. Dezember</span></div><div style="margin-top: 9px">${skala(306, 14, 44, 9, t.accent, t.line)}</div></div>`);
const lock = (inner, extra = '') => `<div style="color: #FFFFFF; ${extra}">${inner}</div>`;
const W7 = (a) => `rgba(255, 255, 255, ${a})`;
/** Sperrbildschirm: rund, rechteckig und als Zeile über der Uhr. */
export function sperre() {
  const ringL = 2 * Math.PI * 27, r = 0.31;
  const rund = (v, u, frac) => `<span style="position: relative; width: 66px; height: 66px; border-radius: 50%; background: ${W7(0.16)}; display: grid; place-items: center"><svg aria-hidden="true" width="66" height="66" viewBox="0 0 66 66" style="position: absolute; inset: 0; display: block"><circle cx="33" cy="33" r="27" fill="none" stroke="${W7(0.26)}" stroke-width="5"></circle><circle cx="33" cy="33" r="27" fill="none" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round" stroke-dasharray="${(ringL * frac).toFixed(1)} ${ringL.toFixed(1)}" transform="rotate(-90 33 33)"></circle></svg><span style="text-align: center"><span style="display: block; ${S(680, 19, 19, num)}">${v}</span><span style="display: block; ${S(560, 9.5, 11)}">${u}</span></span></span>`;
  const zeile = (a, b) => `<div style="display: flex; justify-content: space-between; gap: 8px; ${S(500, 14, 19, num)}"><span style="${cut}">${a}</span><span style="flex: none; font-weight: 640">${b}</span></div>`;
  return board({ title: 'Sperrbildschirm', root: `background: linear-gradient(170deg, #31506B 0%, #1B3146 48%, #0E1A27 100%); color: #FFFFFF; padding: 58px 26px 0; font-family: ${F.sans}`, body: `
<div style="text-align: center; ${S(560, 16, 21, num)}; opacity: 0.92">Urlaub am Meer, 12 Tage</div>
<div aria-hidden="true" style="margin-top: 2px; text-align: center; ${S(640, 92, 100, num)}; letter-spacing: -0.045em">9:41</div>
<div style="margin-top: 14px; display: flex; gap: 16px; align-items: center; justify-content: center">${rund('12', 'Tage', r)}${lock(`<div style="${S(640, 15, 19)}">Urlaub am Meer</div><div style="${S(520, 15, 20, num)}">12 Tage 08:38:43</div><div style="margin-top: 6px">${skala(160, 14, 36, 12, '#FFFFFF', W7(0.34))}</div>`, 'width: 160px')}</div>
<div style="margin-top: 34px; ${S(520, 13, 18)}; opacity: 0.72">Weitere Widgets für den Sperrbildschirm</div>
<div style="margin-top: 14px; display: grid; grid-template-columns: 160px 1fr; gap: 26px 20px; align-items: center">
${lock(zeile('Pflanzen gießen', 'Heute') + zeile('Schulfeier', '17:00') + zeile('Zahnarzt', 'Mi. 10:30'), 'width: 160px')}<span style="${S(480, 13.5, 19)}; opacity: 0.86">Anstehend: die nächsten drei Einträge</span>
${lock(`<div style="${S(640, 15, 19)}">Heute</div><div style="${S(500, 14, 19)}">1 überfällig, 2 heute</div><div style="${S(460, 14, 19)}; opacity: 0.75; ${cut}">Schulfeier 17:00</div>`, 'width: 160px')}<span style="${S(480, 13.5, 19)}; opacity: 0.86">Überblick: was heute ansteht</span>
${rund('9', 'Tage', 0.2)}<span style="${S(480, 13.5, 19)}; opacity: 0.86">Countdown: der Ring zeigt, wie viel Zeit noch bleibt</span>
</div>` });
}
export const blickS = (t) => frame(t, 158, 158, `${kopf(t, 'Überblick', '22. Dez.')}<div style="margin-top: 6px">${[['Überfällig', 1, t.over], ['Heute', 2, t.ink], ['7 Tage', 4, t.ink]].map(([n, v, col]) => `<div style="display: flex; align-items: baseline; justify-content: space-between; height: 34px; border-top: 1px solid ${t.line}; box-sizing: border-box; padding-top: 4px"><span style="${S(500, 13, 18)}; color: ${col === t.over ? col : t.ink2}">${n}</span><span style="${S(640, 22, 26, num)}; letter-spacing: -0.02em; color: ${col}">${v}</span></div>`).join('')}</div>`, null, 15);

// ---------- Tafeln ----------
const tafel = (t, mode, titel, inner) => board({ title: titel, root: `background: ${mode === 'light' ? t.fill : t.page}; color: ${t.ink}; padding: 40px 26px 0; font-family: ${F.sans}`, body: inner });
export function listen(k, mode) {
  const t = THEMES[k][mode], c = LC[mode];
  return tafel(t, mode, `Widgets „Anstehend“ und „Überblick“, ${mode === 'light' ? 'hell' : 'dunkel'}`, `${listeL(t, c)}<div style="margin-top: 20px">${listeM(t, c)}</div><div style="margin-top: 20px; display: flex; gap: 22px">${listeS(t, c)}${blickS(t)}</div>`);
}
export function zeiten(k, mode) {
  const t = THEMES[k][mode], c = LC[mode];
  return tafel(t, mode, `Widgets „Ablaufende Zeit“ und „Countdown“, ${mode === 'light' ? 'hell' : 'dunkel'}`, `${zeitL(t)}<div style="margin-top: 20px">${mode === 'light' ? zeitM(t) : countM(t, c)}</div><div style="margin-top: 20px; display: flex; gap: 22px">${mode === 'light' ? zeitS(t) + countS(t, c) : zeitS(t) + zeitEnde(t)}</div>`);
}
export function farben() {
  const t = THEMES.marine.light, ids = Object.keys(THEMES);
  return tafel(t, 'light', 'Widgets in allen Farbthemen', ids.map((k) => `<div style="margin-bottom: 14px"><div style="margin: 0 2px 6px; display: flex; justify-content: space-between; ${S(560, 13, 17)}; color: ${t.ink2}"><span>${NAMES[k]}, hell</span><span style="width: 156px">dunkel</span></div><div style="display: flex; gap: 22px">${zeitS(THEMES[k].light)}${zeitS(THEMES[k].dark)}</div></div>`).join(''));
}
/** Ein Eintrag im Detail: die Skala ersetzt die frühere Zeichnung. */
export function eintrag(k, mode) {
  const t = THEMES[k][mode], c = LC[mode];
  const z = (n, v, last) => `<div style="display: flex; align-items: center; justify-content: space-between; gap: 16px; min-height: 48px; padding: 0 16px"><span style="${S(500, 15.5, 20)}">${n}</span><span style="${S(460, 15.5, 20)}; color: ${t.ink2}; text-align: right">${v}</span></div>${last ? '' : `<div style="height: 1px; margin-left: 16px; background: ${t.line}"></div>`}`;
  const karte = (inner) => `<div style="margin-top: 12px; border-radius: 14px; background: ${t.card}; overflow: hidden">${inner}</div>`;
  const knopf = (n, voll) => `<button style="appearance: none; border: 0; flex: 1 1 0; height: 48px; border-radius: 12px; background: ${voll ? t.accent : t.card}; color: ${voll ? t.onAccent : t.accent}; ${S(620, 15.5, 20)}">${n}</button>`;
  return board({ title: 'Eintrag im Detail', root: `background: ${t.page}; color: ${t.ink}; padding: 60px 16px 0; font-family: ${F.sans}`, body: `
<div style="display: flex; justify-content: space-between; ${S(560, 16, 22)}; color: ${t.accent}; padding: 0 4px"><span>Zurück</span><span>Bearbeiten</span></div>
<div style="margin-top: 16px; padding: 18px; border-radius: 16px; background: ${t.main}; color: ${t.onMain}">
  <div style="${S(480, 14, 18)}; color: ${mix(t.onMain, 0.76)}">Ereignis, Familie</div>
  <h1 style="margin: 3px 0 0; ${S(660, 23, 29)}; letter-spacing: -0.02em">Urlaub am Meer</h1>
  <div style="margin-top: 12px; display: flex; align-items: baseline">${big('12', 'Tage', 56, t.onMain, mix(t.onMain, 0.8), 19)}</div>
  <div style="margin-top: 14px">${skala(322, 20, 39, 12, t.onMain, mix(t.onMain, 0.26), t.sand)}</div>
  <div style="margin-top: 14px; ${S(540, 16.5, 22)}">Sonntag, 3. Januar 2027, 18:20</div>
  <div style="margin-top: 2px; ${S(460, 13.5, 18)}; color: ${mix(t.onMain, 0.8)}">1 Woche und 5 Tage</div>
</div>
<div style="margin-top: 12px; display: flex; gap: 10px">${knopf('Erledigt', true)}${knopf('Verschieben')}</div>
${karte(z('Ort', 'Flughafen BER, Terminal 1') + z('Notiz', 'Pässe, Ladekabel, Sonnencreme', true))}
${karte(z('Erinnerung', '1 Tag vorher, 09:00') + z('Wiederholung', 'Keine') + z('Liste', 'Familie') + z('Auch in', 'Kalender, Taskpilot', true))}
${tabs(t, 0)}` });
}

/** Angebot nach dem Update: ein Tipp verbindet Kalender und Erinnerungen. */
/** Einmal nach dem Update auf 1.1, vor allem wegen des neuen Namens. Danach folgt „Immer synchron“. */
export function neuigkeiten(k, mode) {
  const t = THEMES[k][mode];
  const punkt = (p, n, x) => `<div style="display: flex; gap: 16px"><svg aria-hidden="true" width="28" height="28" viewBox="0 0 24 24" fill="none" stroke="${t.accent}" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" style="flex: none; margin: 1px 3px 0"><path d="${p}"></path></svg><span><span style="display: block; ${S(620, 17, 22)}">${n}</span><span style="display: block; margin-top: 2px; ${S(450, 15, 21)}; color: ${t.ink2}">${x}</span></span></div>`;
  return board({ title: 'Neu in 1.1, einmal nach dem Update', root: `background: ${t.page}; color: ${t.ink}; padding: 92px 28px 0; font-family: ${F.sans}`, body: `
<div style="display: grid; place-items: center">${app('treppe', k, mode, 88)}</div>
<h1 style="margin: 24px 0 0; text-align: center; ${S(680, 27, 33)}; letter-spacing: -0.02em">Restzeit heißt jetzt Taskpilot</h1>
<p style="margin: 8px 0 0; text-align: center; ${S(460, 17, 24)}; color: ${t.ink2}">Deine Einträge sind alle noch da.</p>
<div style="margin-top: 36px; display: grid; gap: 21px">${punkt('M19.5 9.5A8 8 0 0 0 5 8M4.5 14.5A8 8 0 0 0 19 16M5 3.8V8H9.2M19 20.2V16H14.8', 'Kalender und Erinnerungen', 'Auf Wunsch immer auf demselben Stand, auch beim Abhaken.')}${punkt('M12 3A3 3 0 0 1 15 6V11A3 3 0 0 1 9 11V6A3 3 0 0 1 12 3ZM5.5 11A6.5 6.5 0 0 0 18.5 11M12 17.5V21', 'Ein Satz genügt', 'Getippt oder gesprochen: Datum, Uhrzeit und Ort erkennt die App.')}${punkt('M12 3.5A8.5 8.5 0 0 0 12 20.5C13.6 20.5 14 19.3 13.4 18.2C12.8 17 13.6 15.8 15 15.8H17A3.5 3.5 0 0 0 20.5 12.3C20.5 7.4 16.7 3.5 12 3.5ZM7.8 11.5H7.81M10 7.8H10.01M14.2 7.8H14.21', 'Neues Aussehen', 'Vier Farbthemen, hell und dunkel, und drei App-Symbole zur Wahl.')}${punkt('M5.5 4H9A1.5 1.5 0 0 1 10.5 5.5V9A1.5 1.5 0 0 1 9 10.5H5.5A1.5 1.5 0 0 1 4 9V5.5A1.5 1.5 0 0 1 5.5 4ZM15 4H18.5A1.5 1.5 0 0 1 20 5.5V9A1.5 1.5 0 0 1 18.5 10.5H15A1.5 1.5 0 0 1 13.5 9V5.5A1.5 1.5 0 0 1 15 4ZM5.5 13.5H9A1.5 1.5 0 0 1 10.5 15V18.5A1.5 1.5 0 0 1 9 20H5.5A1.5 1.5 0 0 1 4 18.5V15A1.5 1.5 0 0 1 5.5 13.5ZM15 13.5H18.5A1.5 1.5 0 0 1 20 15V18.5A1.5 1.5 0 0 1 18.5 20H15A1.5 1.5 0 0 1 13.5 18.5V15A1.5 1.5 0 0 1 15 13.5Z', 'Widgets und Sperrbildschirm', 'Ein Strich je Tag zeigt, wie viel Zeit bleibt. Kurz vor einem Termin läuft ein Countdown auf dem Sperrbildschirm.')}</div>
<div style="position: absolute; left: 24px; right: 24px; bottom: 34px"><button style="appearance: none; border: 0; width: 100%; height: 54px; border-radius: 12px; background: ${t.accent}; color: ${t.onAccent}; ${S(620, 17, 22)}">Weiter</button></div>` });
}
export function verbinden(k, mode) {
  const t = THEMES[k][mode];
  const sym = (p) => `<span style="width: 56px; height: 56px; border-radius: 14px; background: ${t.card}; display: grid; place-items: center"><svg aria-hidden="true" width="28" height="28" viewBox="0 0 24 24" fill="none" stroke="${t.accent}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="${p}"></path></svg></span>`;
  const pfeil = `<svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="${t.accent}" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M4 8.5H20M16.5 5L20 8.5L16.5 12M20 15.5H4M7.5 12L4 15.5L7.5 19"></path></svg>`;
  const punkt = (x) => `<div style="display: flex; gap: 12px; ${S(470, 16.5, 23)}"><svg aria-hidden="true" width="18" height="23" viewBox="0 0 24 30" fill="none" stroke="${t.good}" stroke-width="3" stroke-linecap="round" stroke-linejoin="round" style="flex: none"><path d="M4.5 16L9.5 21L19.5 9.5"></path></svg><span>${x}</span></div>`;
  return board({ title: 'Mit Kalender und Erinnerungen verbinden', root: `background: ${t.page}; color: ${t.ink}; padding: 84px 28px 0; font-family: ${F.sans}`, body: `
<div style="display: flex; align-items: center; justify-content: center; gap: 14px">${sym('M4 7.2L5.8 9L9.2 5.4M12.5 7.2H20M4 16.4L5.8 18.2L9.2 14.6M12.5 16.4H20')}${pfeil}${app('treppe', k, mode, 64)}${pfeil}${sym('M6.5 5H17.5A2.5 2.5 0 0 1 20 7.5V17.5A2.5 2.5 0 0 1 17.5 20H6.5A2.5 2.5 0 0 1 4 17.5V7.5A2.5 2.5 0 0 1 6.5 5ZM4 10H20M8 3V6.5M16 3V6.5')}</div>
<h1 style="margin: 30px 0 0; text-align: center; ${S(680, 27, 33)}; letter-spacing: -0.02em">Immer synchron</h1>
<p style="margin: 8px 0 0; text-align: center; ${S(460, 17, 24)}; color: ${t.ink2}">Verbinde Taskpilot mit Kalender und Erinnerungen. Danach läuft alles von selbst.</p>
<div style="margin-top: 32px; display: grid; gap: 16px">${punkt('Deine Einträge stehen auch im Apple Kalender und in Erinnerungen.')}${punkt('Neue Termine und Erinnerungen von dort erscheinen hier.')}${punkt('Abgehakt ist abgehakt, egal in welcher App.')}</div>
<div style="position: absolute; left: 24px; right: 24px; bottom: 34px; text-align: center"><button style="appearance: none; border: 0; width: 100%; height: 54px; border-radius: 12px; background: ${t.accent}; color: ${t.onAccent}; ${S(620, 17, 22)}">Verbinden</button><button style="appearance: none; border: 0; background: transparent; width: 100%; height: 50px; color: ${t.accent}; ${S(540, 17, 22)}">Später</button><p style="margin: 2px 12px 0; ${S(450, 13, 18)}; color: ${t.ink2}">Was verbunden ist, bestimmst du jederzeit in den Einstellungen.</p></div>` });
}
