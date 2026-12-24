import { F, ic, board } from './lib.mjs';
import { status } from './std.mjs';
import { HM } from './hannahmarine.mjs';
import { glyph, GLYPH } from './tabschlange.mjs';
import { M, R, INSET, spot, head as kopf, centre, tail, beads } from './snake.mjs';
import { extra } from './extra.mjs';
import { app } from './icons3.mjs';
export const T = {
  light: { bg: '#FFE9F1', surface: '#FFFFFF', raised: '#FFD0E1', line: '#F6B4CE', ink: '#3B0F27', ink2: '#87445F', pink: '#D6246E', deep: '#A31355', soft: '#F58BB6', on: '#FFFFFF', mint: '#0F7F63', spot: '#FFE1EC' },
  dark: { bg: '#210817', surface: '#34112A', raised: '#4A1A3A', line: '#64264E', ink: '#FFEAF3', ink2: '#EBA9C6', pink: '#FF6BA8', deep: '#B92468', soft: '#7D2550', on: '#2A0718', mint: '#6FE0BF', spot: '#FFD3E4' }
};
// Marine: dieselbe Ansicht in den Farben des Themas Marine
const marine = (t) => ({ bg: t.page, surface: t.card, raised: t.fill, line: t.line, ink: t.ink, ink2: t.ink2, pink: t.accent, deep: t.over, soft: t.main2, on: t.onAccent, mint: t.good, spot: t.sand });
T.lightM = marine(HM.light); T.darkM = marine(HM.dark);
const isLight = (m) => m.startsWith('light');
const R_ = (w, s, l) => `font: ${w} ${s}px/${l}px ${F.round}`;
const tabSnake = (c) => `<svg aria-hidden="true" width="25" height="25" viewBox="0 0 28 28" style="margin: -2px 0">${glyph(GLYPH, c)}</svg>`;
const tabs = (t, act) => `
<nav style="position: absolute; left: 14px; right: 14px; bottom: 22px; height: 62px; padding: 6px; box-sizing: border-box; display: flex; gap: 4px; border-radius: 31px; background: ${t.surface}; box-shadow: 0 6px 18px ${t === T.lightM || t === T.darkM ? 'rgba(12, 28, 56, .24)' : 'rgba(120, 10, 60, .22)'}">
${[['Schlange', 'snake'], ['Kalender', 'calendar'], ['Belohnung', 'gift'], ['Mehr', 'sliders']].map(([n, i], k) => `<button style="appearance: none; border: 0; flex: 1 1 0; padding: 0; border-radius: 25px; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 1px; background: ${k === act ? t.pink : 'transparent'}; color: ${k === act ? t.on : t.ink2}; ${R_(800, 11.5, 14)}">${i === 'snake' ? tabSnake(k === act ? t.on : t.ink2) : ic(i, 21, k === act ? t.on : t.ink2, 2.2).replace('stroke-linejoin="miter" stroke-linecap="square"', 'stroke-linejoin="round" stroke-linecap="round"')}${n}</button>`).join('')}
</nav>`;
// Kopfzeile wie in der Standardansicht: Datum, darunter der Titel. Rechts der Punktestand.
const filterRund = (t) => `<span style="width: 40px; height: 40px; border-radius: 20px; background: ${t.surface}; display: grid; place-items: center"><svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="${t.pink}" stroke-width="2.8" stroke-linecap="round" style="display: block"><path d="M4 7H20M7 12H17M10 17H14"></path></svg></span>`;
const head = (t, title, pts, filter) => `${status(t)}
<header style="display: flex; align-items: flex-end; justify-content: space-between; height: 58px">
  <div><div style="${R_(700, 13, 17)}; color: ${t.ink2}">Di., 22. Dez.</div><h1 style="margin: 2px 0 0; ${R_(900, 31, 36)}; letter-spacing: -0.02em">${title}</h1></div>
  <div style="display: flex; gap: 8px">${filter ? filterRund(t) : ''}<div style="display: flex; align-items: center; gap: 6px; height: 40px; padding: 0 13px; border-radius: 20px; background: ${t.surface}; ${R_(900, 18, 22)}; color: ${t.ink}">${ic('star', 18, t.pink, 2.4)}${pts}</div></div>
</header>`;

// Farben der Schlange, wie in der App
const SN = {
  light: { body: '#D6246E', on: '#FFFFFF', done: '#F7B5CF', inkDone: '#3B0F27', spot: '#FFE1EC', tongue: '#A31355' },
  dark: { body: '#B92468', on: '#FFFFFF', done: '#6E2A52', inkDone: '#FFEAF3', spot: '#FFD3E4', tongue: '#FF9C8A' },
  lightM: { body: HM.light.main, on: '#FFFFFF', done: HM.light.faded, inkDone: HM.light.ink, spot: HM.light.sand, tongue: HM.light.over, pupil: '#0F1B2D' },
  darkM: { body: HM.dark.main, on: '#FFFFFF', done: HM.dark.faded, inkDone: HM.dark.ink, spot: HM.dark.sand, tongue: HM.dark.over, pupil: '#0F1B2D' }
};
/** Die Schlange als Liste: Jede Gerade trägt einen Eintrag. y0 ist die Mitte der Kopfzeile. */
export function koerper(m, y0, items, W = 390, c = SN[m]) {
  const open = items.filter((i) => !i[3]).length, n = items.length, end = W - M.margin - 30, h = kopf(end, y0);
  const row = (i) => y0 + i * M.pitch, seam = row(open) + R;       // Farbwechsel genau in der Mitte der Kehre
  const right = n % 2 === 1, last = row(n), cx = right ? W - INSET : INSET, side = right ? cx + R : cx - R;
  const line = (d, col, clip) => `<path d="${d}" fill="none" stroke="${col}" stroke-width="${M.width}"${clip ? ` clip-path="url(#${clip})"` : ''}></path>`;
  const all = `${centre(h.x + 4, y0, n)}A${R} ${R} 0 0 ${right ? 1 : 0} ${side} ${last + R}`;
  const ex = h.x + h.L * 0.56, ey = h.top + h.H * 0.4, ty = h.top + h.H * 0.66;
  const label = items.map(([name, when, points, done], i) => `<button style="appearance: none; border: 0; position: absolute; left: ${INSET - 34}px; right: ${INSET - 34}px; top: ${row(i + 1) - 24}px; height: 48px; padding: 0; background: transparent; display: flex; align-items: center; gap: 10px; color: ${done ? c.inkDone : c.on}; text-align: left"><span style="flex: none; width: 28px; height: 28px; box-sizing: border-box; border-radius: 50%; border: 3px solid currentColor; display: grid; place-items: center">${done ? ic('check', 14, c.inkDone, 4) : ''}</span><span style="flex: 1 1 0; min-width: 0"><span style="display: block; ${R_(800, 17, 21)}; white-space: nowrap">${name}</span>${when ? `<span style="display: block; ${R_(700, 12.5, 16)}">${when}</span>` : ''}</span>${points ? `<span style="${R_(900, 15.5, 20)}">${points}</span>` : ''}</button>`).join('');
  return `<svg aria-hidden="true" width="${W}" height="844" viewBox="0 0 ${W} 844" style="position: absolute; left: 0; top: 0">
  <defs><clipPath id="oben${m}"><rect x="0" y="0" width="${W}" height="${seam}"></rect></clipPath><clipPath id="unten${m}"><rect x="0" y="${seam}" width="${W}" height="844"></rect></clipPath></defs>
  <path d="${tail(last, right, W)}" fill="${c.done}"></path>
  ${line(all, c.done, `unten${m}`)}
  ${line(all, c.body, `oben${m}`)}
  <path d="M${end - 6} ${ty.toFixed(1)}h23l11 -8m-11 8l11 8" fill="none" stroke="${c.tongue}" stroke-width="4.5" stroke-linecap="round" stroke-linejoin="round"></path>
  <path d="${h.path}" fill="${c.body}"></path>
  ${beads(y0, open, h.x + 34, W).map(([x, y]) => spot(x, y, c.spot)).join('')}
  <circle cx="${ex.toFixed(1)}" cy="${ey.toFixed(1)}" r="15" fill="#FFFFFF"></circle><circle cx="${(ex + 3.5).toFixed(1)}" cy="${(ey + 1).toFixed(1)}" r="8.3" fill="${c.pupil ?? '#3B0F27'}"></circle>
  <path d="M${(end - h.L * 0.36).toFixed(1)} ${(h.by - h.H * 0.2).toFixed(1)}Q${(end - h.L * 0.18).toFixed(1)} ${(h.by - h.H * 0.13).toFixed(1)} ${(end - h.L * 0.06).toFixed(1)} ${(h.by - h.H * 0.27).toFixed(1)}" fill="none" stroke="${c.on}" stroke-width="3.5" stroke-linecap="round"></path>
</svg>
${label}`;
}
export function schlange(m) {
  const t = T[m], c = SN[m];
  const items = [['Wasserfilter wechseln', '3 Tage überfällig', '+10', 0], ['Pflanzen gießen', 'Heute', '+15', 0], ['Miete überwiesen', '', '', 1]];
  return board({
    title: `Schlange${m.endsWith('M') ? ' in Marine' : ''}, ${isLight(m) ? 'hell' : 'dunkel'}`, root: `background: ${t.bg}; color: ${t.ink}; padding: 50px ${M.margin}px 0; font-family: ${F.round}`, body: `
${head(t, 'Taskpilot', 120, true)}
<div style="margin-top: 12px; display: flex; align-items: center; gap: 12px; padding: 11px 14px; border-radius: 22px; background: ${t.surface}">
  <span style="flex: none; width: 42px; height: 42px; border-radius: 50%; background: ${t.raised}; display: grid; place-items: center">${ic('film', 23, t.pink, 2.2)}</span>
  <span style="flex: 1 1 0"><span style="display: block; ${R_(800, 16, 20)}">Kinoabend</span><span style="display: block; margin-top: 5px; height: 9px; border-radius: 5px; background: ${t.raised}"><span style="display: block; width: 80%; height: 9px; border-radius: 5px; background: ${t.pink}"></span></span></span>
  <span style="text-align: right; ${R_(800, 13, 16)}; color: ${t.ink2}">noch<br><span style="${R_(900, 18, 20)}; color: ${t.ink}">30</span></span>
</div>
${koerper(m, 258, items, 390, c)}
<div style="position: absolute; left: ${M.margin}px; bottom: 98px; display: flex; gap: 10px">
  <button style="appearance: none; border: 0; height: 52px; padding: 0 22px 0 18px; border-radius: 26px; display: flex; align-items: center; gap: 8px; background: ${t.ink}; color: ${t.bg}; ${R_(900, 17, 20)}">${ic('plus', 21, t.bg, 3)}Füttern</button>
  <button aria-label="Eintrag einsprechen" style="appearance: none; border: 0; width: 52px; height: 52px; padding: 0; border-radius: 26px; display: grid; place-items: center; background: ${t.surface}">${ic('mic', 22, t.pink, 2.4)}</button>
</div>
${tabs(t, 0)}`
  });
}
export function belohnung(m) {
  const t = T[m];
  const pts = 120;
  const items = [['Pizzaabend', 100, 'pizza'], ['Ausschlafen', 50, 'bed'], ['Kinoabend', 150, 'film'], ['Wochenende im Zelt', 400, 'tent']];
  const card = ([n, c, i]) => {
    const ok = pts >= c;
    return `<div style="padding: 14px; border-radius: 26px; background: ${t.surface}; display: flex; flex-direction: column; gap: 9px; height: 176px; box-sizing: border-box"><span style="width: 52px; height: 52px; border-radius: 50%; background: ${ok ? t.pink : t.raised}; display: grid; place-items: center">${ic(i, 28, ok ? t.on : t.pink, 2.1)}</span><span style="flex: 1 1 0; ${R_(800, 16, 19)}">${n}</span>${ok ? `<button style="appearance: none; border: 0; height: 44px; border-radius: 22px; background: ${t.pink}; color: ${t.on}; ${R_(900, 15, 18)}">Einlösen, ${c}</button>` : `<span style="${R_(800, 14, 18)}; color: ${t.ink2}"><span style="display: block; height: 9px; margin-bottom: 7px; border-radius: 5px; background: ${t.raised}"><span style="display: block; width: ${Math.round((pts / c) * 100)}%; height: 9px; border-radius: 5px; background: ${t.pink}"></span></span>noch ${c - pts} Punkte</span>`}</div>`;
  };
  const zuletzt = [['Pflanzen gegossen', 'Di., 22. Dez.', 15], ['Rechnung bezahlt', 'Di., 22. Dez.', 10], ['Ausschlafen', 'So., 20. Dez.', -50]];
  const eintrag = ([n, d, v], i) => `<div style="display: flex; justify-content: space-between; align-items: center; height: 52px; border-bottom: ${i === zuletzt.length - 1 ? 0 : 1}px solid ${t.line}"><span><span style="display: block; ${R_(700, 16, 20)}">${n}</span><span style="display: block; ${R_(600, 12.5, 16)}; color: ${t.ink2}">${d}</span></span><span style="${R_(900, 16, 20)}; color: ${v > 0 ? t.mint : t.ink2}">${v > 0 ? '+' + v : '−' + -v}</span></div>`;
  return board({
    title: `Hannahconda Beta - Belohnungen, ${m === 'light' ? 'hell' : 'dunkel'}`, root: `background: ${t.bg}; color: ${t.ink}; padding: 50px ${M.margin}px 0; font-family: ${F.round}`, body: `
${head(t, 'Belohnungen', pts)}
<div style="display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 12px; margin-top: 16px">${items.map(card).join('')}</div>
<button style="appearance: none; border: 2.5px dashed ${t.pink}; margin-top: 12px; width: 100%; height: 50px; border-radius: 25px; background: transparent; color: ${t.ink}; ${R_(800, 16, 20)}">Eigene Belohnung anlegen</button>
<h2 style="margin: 16px 0 6px; ${R_(900, 18, 22)}">Zuletzt</h2>
<div style="padding: 0 16px; border-radius: 24px; background: ${t.surface}">${zuletzt.map(eintrag).join('')}</div>
${tabs(t, 2)}`
  });
}

/** Erscheint einmal beim Freischalten. Nur hier und am Schalter in den Einstellungen steht der Name des Modus. */
export function freischalten(m) {
  const t = T[m];
  return board({
    title: 'Hannahconda Beta - freigeschaltet', root: `background: ${m === 'light' ? '#C9A9B6' : '#0B0308'}; color: ${t.ink}; font-family: ${F.round}`, body: `
<section style="position: absolute; left: 0; right: 0; top: 58px; bottom: 0; border-radius: 32px 32px 0 0; background: ${t.bg}; overflow: hidden">
  <div style="position: absolute; left: 0; right: 0; top: 0">${koerper(m, 176, [], 390, SN[m])}</div>
  <div style="position: absolute; left: 28px; right: 28px; top: 366px; text-align: center">
    <p style="margin: 0; ${R_(800, 16, 20)}; color: ${t.pink}">Gefunden!</p>
    <h1 style="margin: 6px 0 0; display: flex; align-items: center; justify-content: center; gap: 9px; ${R_(900, 34, 40)}; letter-spacing: -0.02em">Hannahconda<span style="padding: 2px 10px; border-radius: 12px; background: ${t.raised}; ${R_(800, 14, 20)}; letter-spacing: 0">Beta</span></h1>
    <p style="margin: 12px 0 0; ${R_(600, 17, 24)}; color: ${t.ink2}">Deine Liste ist jetzt eine Schlange. Füttere sie mit Aufgaben, sammle Punkte und löse sie gegen eigene Belohnungen ein.</p>
  </div>
  <div style="position: absolute; left: 24px; right: 24px; bottom: 34px; text-align: center">
    <button style="appearance: none; border: 0; width: 100%; height: 54px; border-radius: 27px; background: ${t.pink}; color: ${t.on}; ${R_(900, 18, 22)}">Los geht’s</button>
    <p style="margin: 14px 0 0; ${R_(600, 13, 18)}; color: ${t.ink2}">Unter „Mehr“ gibt es die Schlange auch in Marine. Ausschalten kannst du den Modus dort jederzeit.</p>
  </div>
</section>`
  });
}

/** „Mehr“ → „Darstellung“ im Spielmodus: Pink oder Marine, alles Weitere wie sonst. */
export function farbwahl(m) {
  const t = T[m], navy = m.endsWith('M'), mode = isLight(m) ? 'light' : 'dark', b = 'appearance: none; border: 0; background: transparent; padding: 0; margin: 0; color: inherit;';
  const sec = (n, v) => `<h2 style="margin: 0; padding: 18px 6px 7px; display: flex; justify-content: space-between; ${R_(800, 14.5, 18)}; color: ${t.ink2}"><span>${n}</span><span style="font-weight: 700">${v ?? ''}</span></h2>`;
  const card = (x) => `<div style="background: ${t.surface}; border-radius: 24px; overflow: hidden">${x}</div>`;
  const cell = (inner, n, on) => `<button style="${b} display: flex; flex-direction: column; align-items: center; gap: 6px"><span style="padding: 3px; border-radius: 18px; border: 2.5px solid ${on ? t.pink : 'transparent'}">${inner}</span><span style="${R_(on ? 800 : 700, 13, 16)}; color: ${on ? t.ink : t.ink2}">${n}</span></button>`;
  const probe = (p, n, on) => cell(`<span style="position: relative; display: block; width: 48px; height: 48px; border-radius: 11px; background: ${p[mode].main}"><span style="position: absolute; right: 8px; bottom: 8px; width: 12px; height: 12px; border-radius: 50%; background: ${p[mode].sand}"></span></span>`, n, on);
  const seg = (names, act) => `<div style="display: flex; padding: 3px; gap: 2px; border-radius: 20px; background: ${t.raised}">${names.map((n, i) => `<button style="${b} flex: 1 1 0; height: 38px; border-radius: 17px; background: ${i === act ? (isLight(m) ? '#FFFFFF' : navy ? HM.dark.raised : extra.hannahconda.dark.raised) : 'transparent'}; color: ${i === act ? t.ink : t.ink2}; ${R_(i === act ? 800 : 700, 15, 20)}">${n}</button>`).join('')}</div>`;
  const tog = `<span aria-hidden="true" style="flex: none; width: 48px; height: 29px; border-radius: 15px; background: ${t.pink}; padding: 2.5px; box-sizing: border-box; display: flex; justify-content: flex-end"><span style="width: 24px; height: 24px; border-radius: 12px; background: ${t.on}"></span></span>`;
  const line = (n, r, last) => `<button style="${b} width: 100%; text-align: left; padding: 0 16px; display: block"><span style="min-height: 52px; display: flex; align-items: center; justify-content: space-between; border-bottom: ${last ? 0 : 1}px solid ${t.line}; ${R_(700, 16.5, 21)}"><span>${n}</span>${r}</span></button>`;
  return board({
    title: 'Farbthema im Schlangen-Modus', root: `background: ${t.bg}; color: ${t.ink}; padding: 50px ${M.margin}px 0; font-family: ${F.round}`, body: `
${status(t)}
<header style="height: 58px"><div style="${R_(700, 13, 17)}; color: ${t.ink2}">Mehr</div><h1 style="margin: 2px 0 0; ${R_(900, 31, 36)}; letter-spacing: -0.02em">Darstellung</h1></header>
${sec('Farbthema', navy ? 'Marine' : 'Pink')}
${card(`<div style="display: grid; grid-template-columns: repeat(4, 1fr); padding: 14px 10px 12px">${probe(extra.hannahconda, 'Pink', !navy)}${probe(HM, 'Marine', navy)}</div>`)}
<p style="margin: 7px 6px 0; ${R_(600, 13, 18)}; color: ${t.ink2}">Die übrigen Farbthemen und die Trennung von Privat und Arbeit gelten wieder, sobald du den Spielmodus ausschaltest.</p>
${sec('App-Symbol')}
${card(`<div style="display: grid; grid-template-columns: repeat(3, 1fr); padding: 14px 10px 12px">${[['treppe', 'Treppe'], ['haken', 'Uhr'], ['hannah', 'Schlange']].map(([x, n], i) => cell(app(x, navy ? 'hannahmarine' : 'hannahconda', mode, 58), n, i === 2)).join('')}</div>`)}
${sec('Hell oder dunkel')}${seg(['System', 'Hell', 'Dunkel'], isLight(m) ? 1 : 2)}
${sec('Beim Öffnen')}
${card(line('Schreibfeld sofort zeigen', tog, true))}
${tabs(t, 3)}`
  });
}

/** „Mehr“ → „Punkteregeln“: einmal festlegen, danach stehen sie nicht mehr im Weg. */
export function regeln(m) {
  const t = T[m], b = 'appearance: none; border: 0; background: transparent; padding: 0; margin: 0; color: inherit;';
  const sec = (n) => `<h2 style="margin: 0; padding: 20px 6px 7px; ${R_(800, 14.5, 18)}; color: ${t.ink2}">${n}</h2>`;
  const foot = (x) => `<p style="margin: 7px 6px 0; ${R_(600, 13, 18)}; color: ${t.ink2}">${x}</p>`;
  const card = (x) => `<div style="background: ${t.surface}; border-radius: 24px; overflow: hidden; padding: 0 16px">${x}</div>`;
  const step = `<span style="flex: none; width: 94px; height: 32px; border-radius: 16px; background: ${t.raised}; display: grid; grid-template-columns: 1fr 1px 1fr; align-items: center; justify-items: center; color: ${t.ink}; ${R_(800, 20, 24)}"><span>−</span><span style="width: 1px; height: 16px; background: ${t.line}"></span><span>+</span></span>`;
  const line = (n, v, last) => `<div style="display: flex; align-items: center; gap: 14px; height: 54px; border-bottom: ${last ? 0 : 1}px solid ${t.line}; ${R_(700, 16.5, 21)}"><span style="flex: 1 1 0">${n}</span><span style="${R_(900, 17, 21)}; color: ${t.pink}">${v}</span>${step}</div>`;
  return board({
    title: 'Punkteregeln unter „Mehr“', root: `background: ${t.bg}; color: ${t.ink}; padding: 50px ${M.margin}px 0; font-family: ${F.round}`, body: `
${status(t)}
<header style="height: 58px"><div style="${R_(700, 13, 17)}; color: ${t.ink2}">Mehr</div><h1 style="margin: 2px 0 0; ${R_(900, 31, 36)}; letter-spacing: -0.02em">Punkteregeln</h1></header>
${sec('Pro Aufgabe')}
${card(line('Aufgabe erledigt', '10') + line('Pünktlich', '+5', true))}
${foot('Beim Bearbeiten kannst du einer Aufgabe eine eigene Punktzahl geben.')}
${sec('Serie')}
${card(line('Tage in Folge', '7') + line('Bonus', '+30', true))}
${foot('Erledigst du 7 Tage in Folge etwas, gibt es 30 Punkte extra.')}
${tabs(t, 3)}`
  });
}
