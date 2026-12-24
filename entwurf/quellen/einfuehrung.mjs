// Einführung: vier Seiten, dann der Start. Jede Seite hat eine Bühne in der Themenfarbe, darunter Titel und Text.
import { F, board } from './lib.mjs';
import { THEMES } from './themes.mjs';
import { LC, status } from './std.mjs';
import { app } from './icons3.mjs';
import { skala } from './widgets.mjs';
const S = (w, s, l, x = '') => `font: ${w} ${s}px/${l}px ${F.sans}; ${x}`;
const num = 'font-variant-numeric: tabular-nums;';
const mix = (hex, a) => { const v = [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16)); return `rgba(${v.join(', ')}, ${a})`; };
const P = {
  mic: 'M12 3A3 3 0 0 1 15 6V11A3 3 0 0 1 9 11V6A3 3 0 0 1 12 3ZM5.5 11A6.5 6.5 0 0 0 18.5 11M12 17.5V21',
  key: 'M4.5 6.5H19.5A1.5 1.5 0 0 1 21 8V16A1.5 1.5 0 0 1 19.5 17.5H4.5A1.5 1.5 0 0 1 3 16V8A1.5 1.5 0 0 1 4.5 6.5ZM7 10H7.01M10.3 10H10.31M13.7 10H13.71M17 10H17.01M8.5 14H15.5',
  share: 'M12 15V3.5M8 7.2L12 3.5L16 7.2M8 10.5H6.5A1.5 1.5 0 0 0 5 12V19A1.5 1.5 0 0 0 6.5 20.5H17.5A1.5 1.5 0 0 0 19 19V12A1.5 1.5 0 0 0 17.5 10.5H16',
  cal: 'M6.5 5H17.5A2.5 2.5 0 0 1 20 7.5V17.5A2.5 2.5 0 0 1 17.5 20H6.5A2.5 2.5 0 0 1 4 17.5V7.5A2.5 2.5 0 0 1 6.5 5ZM4 10H20M8 3V6.5M16 3V6.5',
  list: 'M4 7.2L5.8 9L9.2 5.4M12.5 7.2H20M4 16.4L5.8 18.2L9.2 14.6M12.5 16.4H20',
  pin: 'M12 21C12 21 5.5 14.8 5.5 9.8A6.5 6.5 0 0 1 18.5 9.8C18.5 14.8 12 21 12 21ZM12 12.2A2.4 2.4 0 1 0 12 7.4A2.4 2.4 0 0 0 12 12.2Z',
  check: 'M5.5 12.5L10 17L18.5 7.5', swap: 'M4 8.5H20M16.5 5L20 8.5L16.5 12M20 15.5H4M7.5 12L4 15.5L7.5 19',
  bell: 'M6 16.5V11A6 6 0 0 1 18 11V16.5L19.5 18.5H4.5ZM10 21.3H14', sync: 'M19.5 9.5A8 8 0 0 0 5 8M4.5 14.5A8 8 0 0 0 19 16M5 3.8V8H9.2M19 20.2V16H14.8'
};
const ic = (n, s, c, w = 2) => `<svg aria-hidden="true" width="${s}" height="${s}" viewBox="0 0 24 24" fill="none" stroke="${c}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round" style="display: block; flex: none"><path d="${P[n]}"></path></svg>`;
const B = 'appearance: none; border: 0; background: transparent; padding: 0; margin: 0; color: inherit;';
const W = 358, H = 358;

// ---------- Bühnen ----------
/** Die Treppe aus dem App-Symbol: jede Stufe ein Tag. */
const treppe = (t, mode, step, wert) => {
  const k = W / 1024, X = [0, 232, 506, 780], Y = [322, 496, 670, 844], r = 24, R = 124;
  const stair = `M0 ${Y[0]}H${X[1] - r}Q${X[1]} ${Y[0]} ${X[1]} ${Y[0] + r}V${Y[1]}H${X[2] - r}Q${X[2]} ${Y[1]} ${X[2]} ${Y[1] + r}V${Y[2]}H${X[3] - r}Q${X[3]} ${Y[2]} ${X[3]} ${Y[2] + r}V${Y[3]}H1024V1024H0Z`;
  const bx = [116, 372, 643, 902][step], by = Y[step] - R, dark = mode === 'dark';
  return `<svg aria-hidden="true" width="${W}" height="${H}" viewBox="0 0 1024 1024" style="position: absolute; left: 0; top: 0; display: block"><defs><linearGradient id="g${mode}" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="${dark ? t.accent : '#FFFFFF'}"></stop><stop offset="1" stop-color="${dark ? '#7296C6' : '#BFCBDB'}"></stop></linearGradient><radialGradient id="k${mode}" cx="0.33" cy="0.27" r="0.85"><stop offset="0" stop-color="#FFC0AC"></stop><stop offset="0.55" stop-color="${t.sand}"></stop><stop offset="1" stop-color="#DB8166"></stop></radialGradient></defs>
  <path d="${stair}" fill="url(#g${mode})"></path>
  ${[0, 1, 2, 3].filter((i) => i < step).map((i) => { const a = [116, 372, 643, 902][i], b = [116, 372, 643, 902][i + 1], y = Y[i] - R, y2 = Y[i + 1] - R; return `<path d="M${a} ${y}Q${a + (b - a) * 0.42} ${y - 150} ${b} ${y2}" fill="none" stroke="${mix(t.sand, 0.55)}" stroke-width="7" stroke-dasharray="2 26" stroke-linecap="round"></path>`; }).join('')}
  <circle cx="${bx}" cy="${by}" r="${R}" fill="url(#k${mode})"></circle></svg>
  <div style="position: absolute; right: 22px; top: 22px; text-align: right"><div style="${S(560, 15, 20)}; color: ${mix('#FFFFFF', 0.8)}">Urlaub am Meer</div><div style="${S(700, 46, 54, num)}; letter-spacing: -0.03em; color: #FFFFFF">${wert}</div></div>`;
};
const ring = (c, t, on) => `<span style="flex: none; width: 24px; height: 24px; box-sizing: border-box; border-radius: 50%; border: 1.75px solid ${c}; background: ${on ? c : 'transparent'}; display: grid; place-items: center">${on ? ic('check', 14, t.card, 3) : ''}</span>`;
const chip = (t, i, x) => `<span style="display: inline-flex; align-items: center; gap: 5px; height: 32px; padding: 0 11px; border-radius: 11px; background: ${t.fill}; color: ${t.accent}; ${S(560, 14, 18, num)}">${ic(i, 14, t.accent, 2.2)}${x}</span>`;
const karte = (t, inner, x = '') => `<div style="background: ${t.card}; color: ${t.ink}; border-radius: 14px; ${x}">${inner}</div>`;
const satz = (t, c) => `<div style="position: absolute; left: 18px; right: 18px; top: 34px">
  ${karte(t, `<div style="display: flex; align-items: center; min-height: 84px; padding: 0 12px 0 16px; gap: 8px"><span style="flex: 1 1 0; ${S(500, 18, 25)}">Zahnarzt am Dienstag um 10 Uhr in der Kantstraße<span style="display: inline-block; width: 2px; height: 21px; margin-left: 2px; vertical-align: -4px; background: ${t.accent}"></span></span>${ic('mic', 22, t.accent, 2)}</div>`)}
  <div style="height: 26px; display: grid; place-items: center"><span style="width: 2px; height: 14px; border-radius: 1px; background: ${mix('#FFFFFF', 0.45)}"></span></div>
  ${karte(t, `<div style="display: flex; gap: 12px; padding: 14px 16px 15px">${ring(c.per, t)}<div style="flex: 1 1 0"><div style="${S(620, 17, 24)}">Zahnarzt</div><div style="margin-top: 9px; display: flex; flex-wrap: wrap; gap: 7px">${chip(t, 'cal', 'Di., 29. Dez., 10:00')}${chip(t, 'pin', 'Kantstraße')}</div></div></div>`)}
</div>
<div style="position: absolute; left: 18px; right: 18px; bottom: 20px; display: flex; justify-content: space-around">${[['key', 'Tippen'], ['mic', 'Sprechen'], ['share', 'Teilen']].map(([i, n]) => `<span style="display: flex; align-items: center; gap: 7px; ${S(560, 14, 18)}; color: ${mix('#FFFFFF', 0.92)}">${ic(i, 19, '#FFFFFF', 1.9)}${n}</span>`).join('')}</div>`;
const liste = (t, c) => {
  const teil = (n, titel, col, wert, wc, on, einheit) => `<div style="padding: 0 4px 6px; ${S(560, 13.5, 18)}; color: ${mix('#FFFFFF', 0.82)}">${n}</div>${karte(t, `<div style="display: flex; align-items: center; gap: 12px; height: 56px; padding: 0 16px">${ring(col, t, on)}<span style="flex: 1 1 0; ${S(600, 16.5, 21)}; color: ${on ? t.ink2 : t.ink}; ${on ? 'text-decoration: line-through' : ''}">${titel}</span><span style="text-align: right; ${S(680, einheit ? 19 : 16, 20, num)}; color: ${wc}">${wert}${einheit ? `<span style="display: block; ${S(500, 11.5, 13)}; color: ${t.ink2}">${einheit}</span>` : ''}</span></div>`, 'margin-bottom: 15px')}`;
  return `<div style="position: absolute; left: 18px; right: 18px; top: 45px">${teil('Überfällig', 'Wasserfilter wechseln', c.hau, '−3', t.over, false, 'Tage')}${teil('Heute', 'Pflanzen gießen', c.hau, 'Heute', t.accent, true)}${teil('Ohne Termin', 'Fahrrad zur Werkstatt', c.per, '', t.ink2)}</div>`;
};
const ueberall = (t, mode) => {
  const kachel = (inner, n) => `<span style="display: flex; flex-direction: column; align-items: center; gap: 8px"><span style="position: relative; width: 68px; height: 68px">${inner}<span style="position: absolute; right: -7px; bottom: -7px; width: 24px; height: 24px; border-radius: 50%; border: 2.5px solid ${t.main}; background: ${mode === 'dark' ? '#3E8F55' : t.good}; display: grid; place-items: center; box-sizing: border-box">${ic('check', 13, '#FFFFFF', 3.4)}</span></span><span style="${S(560, 13, 17)}; color: ${mix('#FFFFFF', 0.86)}">${n}</span></span>`;
  const feld = (i) => `<span style="display: grid; place-items: center; width: 68px; height: 68px; border-radius: 16px; background: ${t.card}">${ic(i, 32, t.accent, 1.9)}</span>`;
  const pfeil = `<span style="height: 68px; display: grid; place-items: center">${ic('swap', 24, '#FFFFFF', 2.2)}</span>`;
  return `<div style="position: absolute; left: 24px; right: 24px; top: 44px; display: flex; justify-content: space-between; align-items: flex-start">${kachel(feld('list'), 'Erinnerungen')}${pfeil}${kachel(`<span style="display: block; border-radius: 16px; box-shadow: 0 0 0 1.5px ${mix('#FFFFFF', 0.5)}">${app('treppe', 'marine', mode, 68)}</span>`, 'Taskpilot')}${pfeil}${kachel(feld('cal'), 'Kalender')}</div>
<div style="position: absolute; left: 24px; right: 24px; bottom: 38px"><div style="padding: 0 4px 7px; ${S(560, 13.5, 18)}; color: ${mix('#FFFFFF', 0.82)}">Als Widget</div>${karte(t, `<div style="padding: 13px 16px 15px"><div style="display: flex; align-items: baseline; justify-content: space-between"><span style="${S(620, 15.5, 20)}">Urlaub am Meer</span><span><span style="${S(660, 26, 30, num)}; letter-spacing: -0.03em">12</span><span style="margin-left: 4px; ${S(520, 14, 18)}; color: ${t.ink2}">Tage</span></span></div><div style="margin-top: 9px">${skala(278, 16, 39, 12, t.accent, t.line, t.sand)}</div></div>`)}</div>`;
};

// ---------- Rahmen ----------
const TEXTE = [
  ['Willkommen bei Taskpilot', 'Taskpilot zeigt dir, wie viel Zeit bis zu deinen Aufgaben, Fristen und Terminen bleibt.'],
  ['Ein Satz genügt', 'Tippe oder sprich, was ansteht. Datum, Uhrzeit und Ort erkennt die App. Aus Safari, Mail oder Fotos teilst du es direkt an Taskpilot.'],
  ['Nichts geht unter', 'Überfälliges bleibt stehen, bis es erledigt ist. Was keinen Termin hat, steht gleich nach „Heute“. Wiederkehrendes zählt auf Wunsch ab dem Tag der Erledigung neu.'],
  ['Überall dabei', 'Verbunden mit Kalender und Erinnerungen gilt jede Änderung auf beiden Seiten. Widgets zeigen dir die Zeit, ohne dass du die App öffnest.']
];
/** Seitenanzeige wie die Zeitskala: ein Strich je Seite, der aktuelle ist höher. */
const striche = (t, act) => `<div style="display: flex; align-items: flex-end; gap: 7px; height: 16px">${TEXTE.map((_, i) => `<span style="width: 3px; height: ${i === act ? 16 : 10}px; border-radius: 1.5px; background: ${i === act ? t.accent : mix(t.ink2, 0.45)}"></span>`).join('')}</div>`;
const knopf = (t, n) => `<button style="${B} width: 100%; height: 54px; border-radius: 13px; background: ${t.accent}; color: ${t.onAccent}; ${S(620, 17, 22)}">${n}</button>`;
export function seite(i, mode = 'light') {
  const t = THEMES.marine[mode], c = LC[mode];
  const buehne = [() => treppe(t, mode, 1, '2 Tage'), () => satz(t, c), () => liste(t, c), () => ueberall(t, mode)][i]();
  return board({ title: `Einführung ${i + 1}: ${TEXTE[i][0]}`, root: `background: ${t.page}; color: ${t.ink}; padding: 50px 16px 0; font-family: ${F.sans}`, body: `${status(t)}
<div style="display: flex; justify-content: flex-end; align-items: center; height: 44px; padding: 0 4px; ${S(540, 16, 22)}; color: ${t.accent}">${i < 3 ? 'Überspringen' : ''}</div>
<section style="position: relative; margin-top: 6px; width: ${W}px; height: ${H}px; border-radius: 26px; background: linear-gradient(${t.main2}, ${t.main} 62%); overflow: hidden">${buehne}</section>
<h1 style="margin: 28px 6px 0; ${S(720, 29, 35)}; letter-spacing: -0.024em">${TEXTE[i][0]}</h1>
<p style="margin: 8px 6px 0; ${S(450, 17, 25)}; color: ${t.ink2}">${TEXTE[i][1]}</p>
<div style="position: absolute; left: 22px; bottom: 112px">${striche(t, i)}</div>
<div style="position: absolute; left: 16px; right: 16px; bottom: 40px">${knopf(t, 'Weiter')}</div>` });
}
export function start(mode = 'light') {
  const t = THEMES.marine[mode];
  const zeile = (i, n, s, on) => `<button style="${B} width: 100%; text-align: left; display: flex; align-items: center; gap: 14px; padding: 16px; border-radius: 14px; background: ${t.card}; margin-top: 10px"><span style="width: 28px; display: grid; place-items: center">${on ? `<span style="width: 24px; height: 24px; border-radius: 50%; background: ${t.good}; display: grid; place-items: center">${ic('check', 14, t.card, 3.2)}</span>` : ic(i, 25, t.accent, 1.9)}</span><span style="flex: 1 1 0"><span style="display: block; ${S(610, 16.5, 21)}">${n}</span><span style="display: block; margin-top: 2px; ${S(450, 13.5, 18)}; color: ${t.ink2}">${s}</span></span></button>`;
  const leise = (n) => `<button style="${B} width: 100%; height: 46px; color: ${t.accent}; ${S(540, 16.5, 22)}">${n}</button>`;
  return board({ title: 'Einführung: Gleich geht es los', root: `background: ${t.page}; color: ${t.ink}; padding: 50px 16px 0; font-family: ${F.sans}`, body: `${status(t)}
<div style="display: flex; align-items: center; height: 44px; padding: 0 4px; ${S(540, 16, 22)}; color: ${t.accent}">Zurück</div>
<h1 style="margin: 20px 6px 0; ${S(720, 29, 35)}; letter-spacing: -0.024em">Gleich geht es los</h1>
<p style="margin: 8px 6px 18px; ${S(450, 17, 25)}; color: ${t.ink2}">Beides lässt sich später in den Einstellungen ändern.</p>
${zeile('sync', 'Kalender und Erinnerungen verbunden', 'Einträge erscheinen auf beiden Seiten von selbst.', true)}
${zeile('bell', 'Mitteilungen einschalten', 'Rechtzeitig vor Terminen und wenn etwas überfällig ist.')}
<div style="position: absolute; left: 16px; right: 16px; bottom: 34px">${knopf(t, 'Loslegen')}<div style="height: 6px"></div>${leise('Mit Beispielen starten')}${leise('Aus Sicherung wiederherstellen')}</div>` });
}
