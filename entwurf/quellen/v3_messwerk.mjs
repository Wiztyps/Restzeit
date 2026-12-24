import { F, ic, board, D, LISTS, WEEKS } from './lib.mjs';
import { symbolBoard } from './v1_kante.mjs';

export const T = {
  light: { bg: '#DCDFDB', surface: '#ECEEEA', raised: '#CDD1CB', line: '#B4B9B1', ink: '#1A1C19', ink2: '#4C524A', accent: '#B63C05', fill: '#FF6A1F', onFill: '#1A0B02', over: '#A81B10', lcd: '#1B1E1C', lcdInk: '#ECEEE8', lcdHot: '#FF8A4C', tick: '#6D736A' },
  dark: { bg: '#131513', surface: '#1F2220', raised: '#2D312E', line: '#3C413D', ink: '#EEF0EA', ink2: '#AAB0A6', accent: '#FF8A4C', fill: '#FF7A33', onFill: '#1A0B02', over: '#FF7466', lcd: '#070807', lcdInk: '#ECEEE8', lcdHot: '#FF8A4C', tick: '#7B8178' }
};
const C = (w, s, l, st = 78) => `font: ${w} ${s}px/${l}px ${F.arch}; font-stretch: ${st}%`;

// Zeitskala: jeder Strich ein Tag, Zeiger je Eintrag
const scale = (t, marks, days = 30, w = 326) => {
  const x = (d) => 9 + (d / days) * (w - 18);
  const ticks = Array.from({ length: days + 1 }, (_, i) => `M${x(i).toFixed(1)} 30V${i % 7 === 0 ? 14 : 22}`).join('');
  const nums = [0, 7, 14, 21, 28].map((d) => `<span style="position: absolute; left: ${d === 0 ? 2 : (x(d) - 14).toFixed(0)}px; width: 28px; text-align: ${d === 0 ? 'left' : 'center'}; top: 0; ${C(600, 13, 14)}; color: ${d === 0 ? t.accent : t.ink2}">${d === 0 ? 'heute' : d}</span>`).join('');
  return `<div style="position: relative; width: ${w}px; height: 48px">${nums}<svg aria-hidden="true" width="${w}" height="48" viewBox="0 0 ${w} 48" style="display: block"><path d="${ticks}" stroke="${t.tick}" stroke-width="1.5"></path><path d="M0 31H${w}" stroke="${t.ink}" stroke-width="2"></path>${marks.map((d) => `<polygon points="${x(d)},32 ${x(d) - 7},46 ${x(d) + 7},46" fill="${d === 0 ? t.fill : t.ink}"></polygon>`).join('')}</svg></div>`;
};

const head = (t, act, title = 'Restzeit') => `
<header style="display: flex; align-items: center; justify-content: space-between">
  <h1 style="margin: 0; ${C(700, 38, 40, 74)}; letter-spacing: 0">${title}</h1>
  <div style="display: flex; align-items: center; gap: 6px"><span style="width: 9px; height: 9px; background: ${t.fill}"></span><span style="${C(600, 16, 20)}; color: ${t.ink2}">Di, 22.12.</span><button aria-label="Suchen" style="appearance: none; border: 0; background: transparent; padding: 0; width: 44px; height: 44px; display: grid; place-items: center">${ic('search', 23, t.ink, 1.9)}</button></div>
</header>
${act === null ? '' : `<div style="position: relative; display: flex; margin-top: 8px; padding: 4px; background: ${t.raised}; box-shadow: inset 0 2px 3px rgba(0,0,0,.18)">${['Zeit', 'Listen', 'Alles'].map((n, i) => `<button style="appearance: none; border: 0; flex: 1 1 0; height: 36px; background: ${i === act ? t.surface : 'transparent'}; color: ${t.ink}; ${i === act ? `box-shadow: 0 1px 2px rgba(0,0,0,.35), inset 0 -3px 0 ${t.fill};` : ''} ${C(650, 17, 20)}">${n}</button>`).join('')}</div>`}`;

const lcd = (t, d) => {
  const hot = d !== null && d <= 0;
  const big = d === null ? '–' : d === 0 ? '0' : d < 0 ? '−' + -d : d;
  return `<div style="width: 62px; height: 46px; flex: none; box-sizing: border-box; background: ${t.lcd}; box-shadow: inset 0 0 0 1.5px rgba(0,0,0,.6), 0 1px 0 rgba(255,255,255,.25); color: ${hot ? t.lcdHot : t.lcdInk}; display: flex; align-items: baseline; justify-content: center; gap: 3px; padding-top: 6px"><span style="${C(650, 34, 34, 70)}; font-variant-numeric: tabular-nums">${big}</span>${d === null ? '' : `<span style="${C(600, 13, 14)}">T</span>`}</div>`;
};
const key = (t) => `<button aria-label="Erledigen" style="appearance: none; border: 0; padding: 0; background: transparent; width: 36px; height: 46px; flex: none; display: grid; place-items: center"><span style="display: block; width: 26px; height: 26px; box-sizing: border-box; background: ${t.surface}; border: 1.5px solid ${t.tick}; box-shadow: 0 2px 0 ${t.tick}"></span></button>`;
const row = (t, x, last) => `
<div style="display: flex; align-items: center; gap: 12px; padding: 8px 8px 8px 10px; border-bottom: ${last ? 0 : 1}px solid ${t.line}">
  ${lcd(t, x.d)}
  <div style="flex: 1 1 0; min-width: 0"><div style="${C(650, 19, 22, 84)}; white-space: nowrap; overflow: hidden; text-overflow: ellipsis">${x.t}</div><div style="${C(500, 14, 17, 86)}; color: ${x.d < 0 && x.d !== null ? t.over : t.ink2}">${x.d !== null && x.d < 0 ? 'seit 3 Tagen überfällig' : x.m + (x.l ? ', ' + x.l : '')}</div></div>
  ${x.ev ? `<div style="width: 36px; display: grid; place-items: center">${ic('star', 17, t.ink2, 1.7)}</div>` : key(t)}
</div>`;
const sec = (t, name, n) => `<div style="display: flex; align-items: flex-end; gap: 10px; margin: 14px 0 6px; ${C(650, 16, 18)}"><span>${name}</span><span style="flex: 1 1 0; height: 9px; background: repeating-linear-gradient(90deg, ${t.tick} 0 1.5px, transparent 1.5px 8px)"></span><span style="color: ${t.ink2}">${n}</span></div>`;
const panel = (t, inner) => `<div style="background: ${t.surface}; box-shadow: 0 0 0 1px ${t.line}">${inner}</div>`;

const entry = (t) => `
<div style="position: absolute; left: 20px; right: 20px; bottom: 92px; height: 50px; display: flex; gap: 6px">
  <button style="appearance: none; border: 0; flex: 1 1 0; padding: 0 14px; display: flex; align-items: center; gap: 10px; background: ${t.lcd}; color: ${t.lcdInk}; box-shadow: inset 0 0 0 1.5px rgba(0,0,0,.6), 0 3px 10px rgba(0,0,0,.25); ${C(550, 18, 20, 84)}"><span style="width: 2px; height: 22px; background: ${t.fill}"></span>Neuer Eintrag</button>
  <button aria-label="Einsprechen" style="appearance: none; border: 0; padding: 0; width: 54px; display: grid; place-items: center; background: ${t.fill}; box-shadow: 0 3px 0 #A33E0B, 0 4px 10px rgba(0,0,0,.25)">${ic('mic', 23, t.onFill, 2)}</button>
</div>`;
const tabs = (t, act) => `
<nav style="position: absolute; left: 0; right: 0; bottom: 0; height: 80px; box-sizing: border-box; padding: 6px 8px 24px; display: flex; gap: 5px; background: ${t.raised}">
${[['Übersicht', 'hourglass'], ['Kalender', 'calendar'], ['Statistik', 'chart'], ['Einstellungen', 'sliders']].map(([n, i], k) => `<button style="appearance: none; border: 0; flex: 1 1 0; padding: 0; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 2px; background: ${t.surface}; box-shadow: ${k === act ? `inset 0 3px 0 ${t.fill}, inset 0 5px 6px rgba(0,0,0,.18)` : `0 1px 2px rgba(0,0,0,.4)`}; color: ${k === act ? t.ink : t.ink2}; ${C(600, 13, 15)}">${ic(i, 21, k === act ? t.ink : t.ink2, 1.8)}${n}</button>`).join('')}
</nav>`;
const root = (t) => `background: ${t.bg}; color: ${t.ink}; padding: 54px 20px 0; font-family: ${F.arch}`;

export function zeit(m) {
  const t = T[m];
  return board({
    title: `Messwerk – Zeit, ${m === 'light' ? 'hell' : 'dunkel'}`, root: root(t), body: `
${head(t, 0)}
<div style="margin-top: 12px; padding: 10px 12px 6px; background: ${t.surface}; box-shadow: 0 0 0 1px ${t.line}">${scale(t, [0, 9, 12, 23])}</div>
${sec(t, 'Neu angelegt', 1)}
${panel(t, row(t, D.fresh, true))}
${sec(t, 'Jetzt dran', 2)}
${panel(t, row(t, D.filter) + row(t, D.plants, true))}
${sec(t, 'Nächste 30 Tage', 3)}
${panel(t, row(t, D.concert) + row(t, D.smoke, true))}
${entry(t)}
${tabs(t, 0)}`
  });
}
export function listen(m) {
  const t = T[m];
  const tile = (n, k, hot) => `<button style="appearance: none; border: 0; text-align: left; padding: 10px; display: flex; align-items: center; gap: 12px; height: 70px; background: ${t.surface}; box-shadow: 0 0 0 1px ${t.line}; color: ${t.ink}"><span style="width: 56px; height: 48px; flex: none; background: ${t.lcd}; color: ${hot ? t.lcdHot : t.lcdInk}; display: grid; place-items: center; ${C(650, 32, 32, 70)}">${k}</span><span style="${C(620, 16, 18, 82)}">${n}</span></button>`;
  const lrow = (x, i) => `<div style="display: flex; align-items: center; gap: 12px; height: 52px; padding: 0 10px; border-bottom: ${i === LISTS.length - 1 ? 0 : 1}px solid ${t.line}">${ic(x.i, 23, t.ink, 1.8)}<div style="flex: 1 1 0; ${C(620, 18, 22, 86)}">${x.n}</div>${x.link ? `<div style="display: flex; align-items: center; gap: 5px; ${C(500, 14, 16, 86)}; color: ${t.ink2}"><span style="width: 7px; height: 7px; background: #7FBF6A"></span>${x.link}</div>` : ''}<div style="${C(650, 21, 24, 74)}; min-width: 16px; text-align: right">${x.k}</div>${ic('chev', 14, t.ink2, 2)}</div>`;
  return board({
    title: `Messwerk – Listen, ${m === 'light' ? 'hell' : 'dunkel'}`, root: root(t), body: `
${head(t, 1)}
<div style="display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 8px; margin-top: 14px">${tile('Heute', 1, true)}${tile('Überfällig', 1, true)}${tile('Ohne<br>Termin', 1)}${tile('Alles', 16)}</div>
${sec(t, 'Meine Listen', 5)}
${panel(t, LISTS.map(lrow).join(''))}
${entry(t)}
${tabs(t, 0)}`
  });
}
export function statistik(m) {
  const t = T[m];
  // Rundinstrument: 82 % des Bogens
  const N = 41, r1 = 84, r2 = 104, cx = 210, cy = 118;
  const pt = (r, i) => { const a = Math.PI + (i / (N - 1)) * Math.PI; return `${(cx + r * Math.cos(a)).toFixed(1)} ${(cy + r * Math.sin(a)).toFixed(1)}`; };
  const arc = Array.from({ length: N }, (_, i) => `<path d="M${pt(i % 10 === 0 ? r1 - 8 : r1, i)}L${pt(r2, i)}" stroke="${i / (N - 1) <= 0.82 ? t.lcdHot : '#4A4F4B'}" stroke-width="${i % 10 === 0 ? 4 : 2.5}"></path>`).join('');
  const a = Math.PI + 0.82 * Math.PI, nx = cx + 74 * Math.cos(a), ny = cy + 74 * Math.sin(a);
  const H = 78, max = 3;
  const bars = WEEKS.map(([d, n], i) => `<div style="flex: 1 1 0; display: flex; flex-direction: column; align-items: center; justify-content: flex-end; gap: 4px"><div style="display: flex; flex-direction: column; gap: 3px; width: 100%">${Array.from({ length: 3 }, (_, q) => `<div style="height: 22px; background: ${3 - q <= n ? (i === 0 ? t.fill : t.ink) : t.raised}"></div>`).join('')}</div><div style="height: 16px; white-space: nowrap; ${C(550, 13, 15, 80)}; color: ${t.ink2}">${i % 2 ? "" : d}</div></div>`).join('');
  const k = (n, v, hot) => `<div style="flex: 1 1 0; display: flex; flex-direction: column; gap: 4px"><div style="height: 46px; background: ${t.lcd}; color: ${hot ? t.lcdHot : t.lcdInk}; display: grid; place-items: center; ${C(650, 32, 32, 70)}">${v}</div><div style="${C(550, 14, 16, 84)}; color: ${t.ink2}; text-align: center">${n}</div></div>`;
  return board({
    title: `Messwerk – Statistik, ${m === 'light' ? 'hell' : 'dunkel'}`, root: root(t), body: `
${head(t, null, 'Statistik')}
<section style="position: relative; margin-top: 10px; height: 158px; padding: 10px 20px; box-sizing: border-box; background: ${t.lcd}; color: ${t.lcdInk}">
  <svg aria-hidden="true" width="310" height="124" viewBox="0 0 310 124" style="display: block">${arc}<path d="M${cx} ${cy}L${nx.toFixed(1)} ${ny.toFixed(1)}" stroke="${t.lcdInk}" stroke-width="3"></path><rect x="${cx - 5}" y="${cy - 5}" width="10" height="10" fill="${t.lcdInk}"></rect></svg>
  <div style="position: absolute; left: 16px; top: 16px; ${C(650, 50, 46, 70)}">82 %</div>
  <div style="position: absolute; left: 16px; bottom: 16px; ${C(500, 15, 18, 86)}">9 von 11<br>pünktlich</div>
</section>
<div style="display: flex; gap: 8px; margin-top: 10px">${k('offen', 8)}${k('überfällig', 1, true)}${k('erledigt, 30 Tage', 6)}</div>
${sec(t, 'Was auf dich zukommt', 'pro Woche')}
${panel(t, `<div style="display: flex; gap: 8px; padding: 12px 12px 8px">${bars}</div>`)}
${sec(t, 'Nach Liste', 11)}
${panel(t, `<div style="display: grid; grid-template-columns: 78px 1fr 14px; gap: 9px 10px; align-items: center; padding: 12px; ${C(600, 15, 16, 84)}">${LISTS.slice(0, 4).map((x) => `<span>${x.n}</span><span style="height: 12px; width: ${(x.k / 4) * 100}%; background: repeating-linear-gradient(90deg, ${t.ink} 0 5px, transparent 5px 7px)"></span><span style="text-align: right">${x.k}</span>`).join('')}</div>`)}
${sec(t, 'Oft zu spät', 1)}
${panel(t, `<div style="display: flex; justify-content: space-between; align-items: baseline; padding: 11px 12px"><span style="${C(650, 18, 20, 84)}">Pflanzen gießen</span><span style="${C(500, 14, 17, 86)}; color: ${t.ink2}">2 von 6, im Schnitt 1 Tag</span></div>`)}
${tabs(t, 2)}`
  });
}
export const widgetS = (t) => {
  const N = 30, cx = 79, cy = 79;
  const pt = (r, i) => { const a = -Math.PI / 2 + (i / N) * 2 * Math.PI; return `${(cx + r * Math.cos(a)).toFixed(1)} ${(cy + r * Math.sin(a)).toFixed(1)}`; };
  return `
<div style="position: relative; width: 158px; height: 158px; border-radius: 24px; overflow: hidden; background: #1B1E1C; color: #ECEEE8">
  <svg aria-hidden="true" width="158" height="158" viewBox="0 0 158 158" style="position: absolute; inset: 0">${Array.from({ length: N }, (_, i) => `<path d="M${pt(56, i)}L${pt(68, i)}" stroke="${i < 9 ? '#FF6A1F' : '#565C57'}" stroke-width="5"></path>`).join('')}</svg>
  <div style="position: absolute; inset: 0; display: flex; flex-direction: column; align-items: center; justify-content: center"><span style="${C(650, 58, 48, 70)}">9</span><span style="${C(600, 15, 18, 84)}">Tage</span></div>
</div>`;
};
export const widgetM = (t) => `
<div style="position: relative; width: 338px; height: 158px; box-sizing: border-box; padding: 14px 16px; border-radius: 24px; overflow: hidden; background: ${T.light.surface}; color: ${T.light.ink}">
  <div style="display: flex; justify-content: space-between; ${C(650, 18, 20, 86)}"><span>Konzert Stadthalle</span><span style="${C(500, 15, 20, 86)}; color: ${T.light.ink2}">31.12., 20:00</span></div>
  <div style="display: flex; gap: 6px; margin-top: 8px"><div style="flex: 0 0 92px; height: 54px; background: #1B1E1C; color: #ECEEE8; display: flex; justify-content: center; align-items: baseline; gap: 4px; padding-top: 7px; box-sizing: border-box"><span style="${C(650, 42, 42, 70)}">9</span><span style="${C(600, 15, 16)}">T</span></div><div style="flex: 1 1 0; height: 54px; background: #1B1E1C; color: #FF8A4C; display: grid; place-items: center; ${C(600, 38, 40, 74)}; font-variant-numeric: tabular-nums">10:35:42</div></div>
  <div style="margin-top: 5px; margin-left: -3px">${scale(T.light, [9], 30, 312)}</div>
</div>`;
export const symbol = () => symbolBoard('Messwerk', 'messwerk', '#C4C9C2', T.light.ink, widgetS(), widgetM(), F.arch);
