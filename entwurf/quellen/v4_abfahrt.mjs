import { F, ic, board, D, LISTS, WEEKS } from './lib.mjs';
import { symbolBoard } from './v1_kante.mjs';

export const T = {
  light: { bg: '#F2F3F0', surface: '#FFFFFF', raised: '#E2E4DF', line: '#C6CAC2', ink: '#101216', ink2: '#525860', accent: '#101216', fill: '#FFD21F', onFill: '#101216', over: '#B3270F', flapU: '#23272F', flapL: '#171A20', flapInk: '#FFFFFF', flapHot: '#FFD21F', flapOver: '#FF9A80', nav: '#101216', navInk: '#C9CDD3' },
  dark: { bg: '#0D0F13', surface: '#14171D', raised: '#20242C', line: '#2D333D', ink: '#F7F8F4', ink2: '#A8AFBB', accent: '#FFD21F', fill: '#FFD21F', onFill: '#101216', over: '#FF8D73', flapU: '#2B313B', flapL: '#1D2129', flapInk: '#FFFFFF', flapHot: '#FFD21F', flapOver: '#FF9A80', nav: '#07080A', navInk: '#A8AFBB' }
};
const C = (w, s, l, st = 75) => `font: ${w} ${s}px/${l}px ${F.arch}; font-stretch: ${st}%`;
const CODE = { per: 'PER', hau: 'HAU', fin: 'FIN', aut: 'AUT', fam: 'FAM' };

// Klappziffern
export const flaps = (t, str, w = 22, h = 34, color) => `<div style="display: flex; gap: 2px">${[...str].map((ch) => `<div style="position: relative; width: ${w}px; height: ${h}px; background: linear-gradient(${t.flapU} 0 50%, ${t.flapL} 50% 100%); color: ${color ?? t.flapInk}; display: grid; place-items: center; ${C(650, Math.round(h * 0.86), h, 70)}"><span>${ch === ' ' ? '&nbsp;' : ch}</span><span style="position: absolute; left: 0; right: 0; top: ${h / 2 - 1}px; height: 1px; background: ${t.bg === '#F2F3F0' ? '#000000' : t.bg}"></span></div>`).join('')}</div>`;

const head = (t, act, title = 'Restzeit') => `
<header style="margin: -58px -20px 0; padding: 58px 20px 0; background: ${t.nav}; color: #FFFFFF">
  <div style="display: flex; align-items: center; justify-content: space-between; height: 46px"><h1 style="margin: 0; ${C(700, 34, 36, 78)}">${title}</h1><div style="display: flex; align-items: center; gap: 4px"><span style="${C(600, 20, 24)}; color: ${t.fill}">Di 22.12.</span><button aria-label="Suchen" style="appearance: none; border: 0; background: transparent; padding: 0; width: 44px; height: 44px; display: grid; place-items: center">${ic('search', 23, '#FFFFFF', 2)}</button></div></div>
  ${act === null ? `<div style="height: 10px"></div>` : `<div style="display: flex; margin: 6px -20px 0; padding: 0 20px">${['Zeit', 'Listen', 'Alles'].map((n, i) => `<button style="appearance: none; border: 0; flex: 1 1 0; height: 42px; background: ${i === act ? t.fill : 'transparent'}; color: ${i === act ? t.onFill : '#FFFFFF'}; ${C(650, 18, 20, 84)}">${n}</button>`).join('')}</div>`}
</header>`;

const box = (t) => `<button aria-label="Erledigen" style="appearance: none; border: 0; background: transparent; padding: 0; width: 32px; height: 44px; display: grid; place-items: center; flex: none"><span style="display: block; width: 24px; height: 24px; box-sizing: border-box; border: 2px solid ${t.ink}"></span></button>`;
const code = (t, c) => `<span style="flex: none; width: 34px; height: 20px; display: grid; place-items: center; background: ${t.ink}; color: ${t.bg}; ${C(700, 13, 14, 84)}">${CODE[c]}</span>`;
const row = (t, x) => {
  const s = x.d === null ? '  –' : String(Math.abs(x.d)).padStart(3, ' ');
  const col = x.d === null ? t.flapInk : x.d < 0 ? t.flapOver : x.d === 0 ? t.flapHot : t.flapInk;
  const sub = x.d !== null && x.d < 0 ? `<span style="color: ${t.over}; font-weight: 700">3 Tage verspätet</span>` : x.d === 0 ? 'heute, wöchentlich' : x.d === null ? 'ohne Termin' : x.m;
  return `<div style="display: flex; align-items: center; gap: 12px; height: 60px; border-bottom: 1px solid ${t.line}">${flaps(t, x.d === null ? ' – ' : s, 22, 38, col)}<div style="flex: 1 1 0; min-width: 0"><div style="${C(650, 20, 23, 80)}; white-space: nowrap; overflow: hidden; text-overflow: ellipsis">${x.t}</div><div style="${C(500, 14, 17, 86)}; color: ${t.ink2}">${sub}</div></div>${code(t, x.c)}${x.ev ? '<div style="width: 32px"></div>' : box(t)}</div>`;
};
const sec = (t, name, n, hot) => `<div style="display: flex; justify-content: space-between; align-items: center; height: 26px; margin: 12px -20px 0; padding: 0 20px; background: ${hot ? t.fill : t.raised}; color: ${hot ? t.onFill : t.ink}; ${C(650, 15, 18, 84)}"><span>${name}</span><span>${n}</span></div>`;
const entry = (t) => `
<div style="position: absolute; left: 20px; right: 20px; bottom: 94px; height: 48px; display: flex; box-shadow: 0 6px 16px rgba(0,0,0,.28)">
  <button style="appearance: none; border: 0; flex: 1 1 0; padding: 0 14px; display: flex; align-items: center; gap: 10px; background: ${t.bg === '#F2F3F0' ? '#FFFFFF' : t.raised}; color: ${t.ink2}; ${C(550, 18, 20, 84)}">${ic('plus', 20, t.ink, 2.4)}Neuer Eintrag</button>
  <button aria-label="Einsprechen" style="appearance: none; border: 0; padding: 0; width: 54px; display: grid; place-items: center; background: ${t.fill}">${ic('mic', 23, t.onFill, 2.1)}</button>
</div>`;
const tabs = (t, act) => `
<nav style="position: absolute; left: 0; right: 0; bottom: 0; height: 80px; display: flex; background: ${t.nav}">
${[['Übersicht', 'hourglass'], ['Kalender', 'calendar'], ['Statistik', 'chart'], ['Einstellungen', 'sliders']].map(([n, i], k) => `<button style="appearance: none; border: 0; background: ${k === act ? t.fill : 'transparent'}; padding: 0; height: 56px; flex: 1 1 0; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 3px; color: ${k === act ? t.onFill : t.navInk}; ${C(600, 13, 15, 86)}">${ic(i, 22, k === act ? t.onFill : t.navInk, 2)}${n}</button>`).join('')}
</nav>`;
const root = (t) => `background: ${t.bg}; color: ${t.ink}; padding: 58px 20px 0; font-family: ${F.arch}`;

export function zeit(m) {
  const t = T[m];
  return board({
    title: `Abfahrt – Zeit, ${m === 'light' ? 'hell' : 'dunkel'}`, root: root(t), body: `
${head(t, 0)}
<div style="display: flex; gap: 12px; margin-top: 10px; ${C(600, 13, 15, 86)}; color: ${t.ink2}"><span style="width: 70px">Tage</span><span style="flex: 1 1 0">Eintrag</span><span style="width: 34px">Liste</span><span style="width: 32px"></span></div>
${sec(t, 'Neu angelegt', 1, true).replace('margin: 12px', 'margin: 4px')}
${row(t, D.fresh)}
${sec(t, 'Jetzt', 2)}
${row(t, D.filter)}${row(t, D.plants)}
${sec(t, 'Nächste 30 Tage', 3)}
${row(t, D.concert)}${row(t, D.smoke)}${row(t, D.anna).replace(`border-bottom: 1px solid ${t.line}`, 'border-bottom: 0')}
${entry(t)}
${tabs(t, 0)}`
  });
}
export function listen(m) {
  const t = T[m];
  const tile = (n, k, hot) => `<button style="appearance: none; border: 0; text-align: left; padding: 10px 12px; height: 76px; display: flex; flex-direction: column; justify-content: space-between; background: ${hot ? t.fill : t.surface}; color: ${hot ? t.onFill : t.ink}; ${hot ? '' : `box-shadow: inset 0 0 0 1px ${t.line}`}"><span style="${C(650, 32, 30, 72)}">${k}</span><span style="${C(600, 16, 18, 86)}">${n}</span></button>`;
  const lrow = (x) => `<div style="display: flex; align-items: center; gap: 14px; height: 52px; border-bottom: 1px solid ${t.line}">${flaps(t, String(x.k).padStart(2, ' '), 20, 32)}<div style="flex: 1 1 0; ${C(650, 20, 22, 82)}">${x.n}</div>${x.link ? `<div style="display: flex; align-items: center; gap: 6px; ${C(500, 14, 16, 86)}; color: ${t.ink2}">${ic('sync', 15, t.ink2, 2)}${x.link}</div>` : ''}${code(t, x.c)}</div>`;
  return board({
    title: `Abfahrt – Listen, ${m === 'light' ? 'hell' : 'dunkel'}`, root: root(t), body: `
${head(t, 1)}
<div style="display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 8px; margin-top: 16px">${tile('Heute', 1, true)}${tile('Überfällig', 1)}${tile('Ohne Termin', 1)}${tile('Alles', 16)}</div>
${sec(t, 'Meine Listen', 5).replace('margin: 12px', 'margin: 18px')}
${LISTS.map(lrow).join('')}
${entry(t)}
${tabs(t, 0)}`
  });
}
export function statistik(m) {
  const t = T[m];
  const H = 74, max = 3;
  const bars = WEEKS.map(([d, n], i) => `<div style="flex: 1 1 0; display: flex; flex-direction: column; align-items: center; justify-content: flex-end; gap: 5px"><div style="${C(650, 16, 18)}">${n}</div><div style="width: 100%; height: ${(n / max) * H}px; background: ${i === 0 ? t.fill : t.ink}"></div><div style="height: 16px; white-space: nowrap; ${C(550, 13, 15, 82)}; color: ${t.ink2}">${i % 2 ? "" : d}</div></div>`).join('');
  const k = (n, v, c, g = 1) => `<div style="flex: ${g} 1 0; padding: 10px 12px; background: ${t.surface}; box-shadow: inset 0 0 0 1px ${t.line}"><div style="${C(650, 32, 32, 72)}; color: ${c ?? t.ink}">${v}</div><div style="${C(500, 14, 17, 84)}; color: ${t.ink2}">${n}</div></div>`;
  return board({
    title: `Abfahrt – Statistik, ${m === 'light' ? 'hell' : 'dunkel'}`, root: root(t), body: `
${head(t, null, 'Statistik')}
<section style="margin: 0 -20px; padding: 16px 20px; background: ${t.fill}; color: ${t.onFill}; display: flex; align-items: center; justify-content: space-between">
  ${flaps(t, '82%', 44, 72, '#FFFFFF')}
  <div style="text-align: right"><div style="${C(700, 24, 26, 80)}">pünktlich</div><div style="${C(550, 16, 20, 84)}">9 von 11 Aufgaben,<br>2 mit Verspätung</div></div>
</section>
<div style="display: flex; gap: 8px; margin-top: 12px">${k('offen', 8)}${k('überfällig', 1, t.over)}${k('erledigt, 30 Tage', 6, null, 1.35)}</div>
${sec(t, 'Was auf dich zukommt', 'pro Woche')}
<div style="display: flex; gap: 8px; align-items: flex-end; height: 122px; padding-top: 6px">${bars}</div>
${sec(t, 'Nach Liste', 11)}
<div style="display: grid; grid-template-columns: 34px 78px 1fr 14px; gap: 8px 10px; align-items: center; padding-top: 10px; ${C(600, 16, 20, 82)}">${LISTS.slice(0, 4).map((x) => `${code(t, x.c)}<span>${x.n}</span><span style="height: 14px; width: ${(x.k / 4) * 100}%; background: ${t.ink}"></span><span style="text-align: right">${x.k}</span>`).join('')}</div>
${sec(t, 'Oft verspätet', 1)}
<div style="display: flex; justify-content: space-between; align-items: baseline; padding-top: 9px"><span style="${C(650, 19, 22, 82)}">Pflanzen gießen</span><span style="${C(500, 15, 18, 84)}; color: ${t.ink2}">2 von 6, im Schnitt 1 Tag</span></div>
${tabs(t, 2)}`
  });
}
export const widgetS = () => {
  const t = T.dark;
  return `
<div style="position: relative; width: 158px; height: 158px; box-sizing: border-box; padding: 14px; border-radius: 24px; overflow: hidden; background: ${t.bg}; color: ${t.ink}">
  <div style="${C(650, 17, 19, 82)}">Konzert Stadthalle</div>
  <div style="margin-top: 11px">${flaps(t, '009', 41, 66, t.fill)}</div>
  <div style="display: flex; justify-content: space-between; margin-top: 11px; ${C(600, 16, 18, 82)}; color: ${t.ink2}"><span>Tage noch</span><span>31.12.</span></div>
</div>`;
};
export const widgetM = () => {
  const t = T.light;
  return `
<div style="position: relative; width: 338px; height: 158px; box-sizing: border-box; border-radius: 24px; overflow: hidden; background: ${t.surface}; color: ${t.ink}">
  <div style="display: flex; justify-content: space-between; align-items: center; height: 46px; padding: 0 18px; background: ${t.fill}; ${C(700, 20, 22, 82)}"><span>Konzert Stadthalle</span><span style="${C(600, 16, 20, 82)}">31.12., 20:00</span></div>
  <div style="display: flex; justify-content: space-between; padding: 15px 18px 0"><div>${flaps(t, '009', 36, 58, t.flapHot)}<div style="${C(550, 14, 17, 86)}; color: ${t.ink2}; margin-top: 4px">Tage</div></div><div><div style="width: 170px; height: 58px; background: ${t.flapL}; color: #FFFFFF; display: grid; place-items: center; ${C(620, 40, 44, 74)}; font-variant-numeric: tabular-nums">10:35:42</div><div style="${C(550, 14, 17, 86)}; color: ${t.ink2}; margin-top: 4px">Stunden, Minuten, Sekunden</div></div></div>
</div>`;
};
export const symbol = () => symbolBoard('Abfahrt', 'abfahrt', '#C9CCC6', T.light.ink, widgetS(), widgetM(), F.arch);
