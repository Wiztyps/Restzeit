import { F, ic, cut, board, D, LISTS, WEEKS } from './lib.mjs';
import { svg } from './logos.mjs';

export const T = {
  light: { bg: '#EFEEF6', surface: '#FFFFFF', raised: '#E0DDEE', line: '#D8D5E6', ink: '#17152B', ink2: '#5A5674', accent: '#4337D2', on: '#FFFFFF', over: '#B8243A', today: '#8A5200', sand: '#F2B33D', track: '#E4E1F0', done: '#1E7A4C',
    per: '#4337D2', hau: '#1F7F5C', fin: '#A85B00', aut: '#2A6DB0', fam: '#A03A78' },
  dark: { bg: '#0E0D18', surface: '#1B192A', raised: '#2A2740', line: '#34314D', ink: '#F3F2FC', ink2: '#ABA7CA', accent: '#978DFF', on: '#120F2E', over: '#FF7F8C', today: '#FFC65C', sand: '#FFC65C', track: '#2C2944', done: '#5FD39A',
    per: '#7A6FF5', hau: '#2F9E75', fin: '#C9771A', aut: '#3F86CF', fam: '#C2559A' }
};

const seg = (t, act) => {
  const items = ['Zeit', 'Listen', 'Alles'];
  return `<div style="display: flex; margin-top: 16px">${items.map((n, i) => {
    const on = i === act;
    const clip = i === 0 ? 'polygon(0 0,100% 0,calc(100% - 12px) 100%,0 100%)' : i === 2 ? 'polygon(12px 0,100% 0,100% 100%,0 100%)' : 'polygon(12px 0,100% 0,calc(100% - 12px) 100%,0 100%)';
    return `<button style="appearance: none; border: 0; flex: 1 1 0; height: 40px; margin: 0 ${i < 2 ? '-5px' : '0'} 0 0; background: ${on ? t.accent : t.raised}; color: ${on ? t.on : t.ink}; clip-path: ${clip}; font: 700 14px/1 ${F.sans}">${n}</button>`;
  }).join('')}</div>`;
};

const head = (t, act, title = 'Restzeit') => `
<header style="display: flex; align-items: flex-end; justify-content: space-between">
  <div>
    <div style="font: 600 13px/18px ${F.sans}; color: ${t.ink2}">Dienstag, 22. Dezember</div>
    <h1 style="margin: 2px 0 0; font: 800 34px/38px ${F.sans}; letter-spacing: -0.03em">${title}</h1>
  </div>
  <button aria-label="Suchen" style="appearance: none; border: 0; padding: 0; width: 44px; height: 44px; display: grid; place-items: center; background: transparent; color: ${t.ink}">${ic('search', 24, t.ink, 2)}</button>
</header>
${act === null ? '' : seg(t, act)}`;

const icon = (t, c, i, s = 36) => `<div style="width: ${s}px; height: ${s}px; flex: none; display: grid; place-items: center; background: ${t[c]}; clip-path: ${cut(0, 0, s * 0.26, 0)}">${ic(i, s * 0.56, '#FFFFFF', 2)}</div>`;

const box = (t) => `<button aria-label="Erledigen" style="appearance: none; border: 0; background: transparent; padding: 0; width: 28px; height: 44px; display: grid; place-items: center; flex: none"><span style="display: block; width: 22px; height: 22px; box-sizing: border-box; border: 2px solid ${t.ink2}"></span></button>`;

const num = (t, d) => {
  if (d === null) return `<div style="width: 46px; text-align: right; font: 600 12px/14px ${F.sans}; color: ${t.ink2}">ohne<br>Termin</div>`;
  const c = d < 0 ? t.over : d === 0 ? t.today : t.ink;
  if (d === 0) return `<div style="width: 52px; text-align: right; font: 800 17px/20px ${F.sans}; color: ${c}">Heute</div>`;
  return `<div style="width: 46px; text-align: right; color: ${c}"><div style="font: 800 25px/25px ${F.sans}; letter-spacing: -0.03em">${d < 0 ? '−' + -d : d}</div><div style="font: 600 11px/13px ${F.sans}">Tage</div></div>`;
};

const strip = (t, x) => {
  if (x.d === null) return `<div style="height: 4px; margin-top: 10px"></div>`;
  if (x.d < 0) return `<div style="height: 4px; margin-top: 10px; background: repeating-linear-gradient(135deg, ${t.over} 0 5px, transparent 5px 9px)"></div>`;
  return `<div style="height: 4px; margin-top: 10px; background: ${t.track}"><div style="height: 4px; width: ${Math.round((x.p ?? 0) * 100)}%; background: ${t.sand}"></div></div>`;
};

const row = (t, x) => `
<div style="padding: 10px 12px 0 14px">
  <div style="display: flex; align-items: center; gap: 12px">
    ${icon(t, x.c, x.i)}
    <div style="flex: 1 1 0; min-width: 0">
      <div style="font: 650 16px/20px ${F.sans}; white-space: nowrap; overflow: hidden; text-overflow: ellipsis">${x.t}</div>
      <div style="font: 500 12px/16px ${F.sans}; color: ${t.ink2}; white-space: nowrap; overflow: hidden; text-overflow: ellipsis">${x.m}${x.l ? ' · ' + x.l : ''}</div>
    </div>
    ${num(t, x.d)}
    ${x.ev ? `<div style="width: 28px; flex: none"></div>` : box(t)}
  </div>
  ${strip(t, x)}
</div>`;

const sec = (t, name, n, color) => `<div style="display: flex; justify-content: space-between; margin: 14px 2px 6px; font: 700 13px/16px ${F.sans}; color: ${color ?? t.ink}"><span>${name}</span><span style="color: ${t.ink2}">${n}</span></div>`;
const card = (t, inner) => `<div style="background: ${t.surface}; clip-path: ${cut(0, 16, 0, 0)}">${inner}</div>`;

const entry = (t) => `
<div style="position: absolute; left: 20px; right: 20px; bottom: 92px; height: 48px; display: flex; filter: drop-shadow(0 4px 10px rgba(14,13,24,.18))">
  <button style="appearance: none; border: 0; flex: 1 1 0; height: 48px; padding: 0 14px; display: flex; align-items: center; gap: 10px; background: ${t.surface}; color: ${t.ink2}; font: 500 15px/1 ${F.sans}">${ic('plus', 20, t.accent, 2.4)}Neuer Eintrag</button>
  <button aria-label="Einsprechen" style="appearance: none; border: 0; padding: 0; width: 52px; height: 48px; display: grid; place-items: center; background: ${t.accent}; clip-path: ${cut(0, 14, 0, 0)}">${ic('mic', 22, t.on, 2)}</button>
</div>`;

const tabs = (t, act) => `
<nav style="position: absolute; left: 0; right: 0; bottom: 0; height: 80px; display: flex; background: ${t.surface}; border-top: 1px solid ${t.line}">
${[['Übersicht', 'hourglass'], ['Kalender', 'calendar'], ['Statistik', 'chart'], ['Einstellungen', 'sliders']].map(([n, i], k) => `<button style="appearance: none; border: 0; border-top: 3px solid ${k === act ? t.accent : 'transparent'}; background: transparent; padding: 7px 0 0; flex: 1 1 0; display: flex; flex-direction: column; align-items: center; gap: 4px; color: ${k === act ? t.accent : t.ink2}; font: 600 11px/14px ${F.sans}">${ic(i, 23, k === act ? t.accent : t.ink2, k === act ? 2.2 : 1.7)}${n}</button>`).join('')}
</nav>`;

export function zeit(m) {
  const t = T[m];
  return board({
    title: `Kante – Zeit, ${m === 'light' ? 'hell' : 'dunkel'}`, root: `background: ${t.bg}; color: ${t.ink}; padding: 58px 20px 0; font-family: ${F.sans}`, body: `
${head(t, 0)}
${sec(t, 'Neu angelegt', 1, t.accent)}
${card(t, row(t, D.fresh))}
${sec(t, 'Überfällig', 1, t.over)}
${card(t, row(t, D.filter))}
${sec(t, 'Heute', 1, t.today)}
${card(t, row(t, D.plants))}
${sec(t, 'Nächste 30 Tage', 2)}
${card(t, row(t, D.concert) + row(t, D.smoke))}
${entry(t)}
${tabs(t, 0)}`
  });
}

export function listen(m) {
  const t = T[m];
  const tile = (n, k, i, c) => `<button style="appearance: none; border: 0; text-align: left; height: 82px; padding: 12px; display: flex; flex-direction: column; justify-content: space-between; background: ${t.surface}; color: ${t.ink}; clip-path: ${cut(0, 16, 0, 0)}">
  <span style="width: 100%; display: flex; justify-content: space-between; align-items: center">${ic(i, 24, c, 2.2)}<span style="font: 800 26px/26px ${F.sans}; letter-spacing: -0.03em; padding-right: 10px">${k}</span></span>
  <span style="font: 650 14px/18px ${F.sans}; color: ${t.ink2}">${n}</span></button>`;
  const lrow = (x, last) => `<div style="display: flex; align-items: center; gap: 12px; height: 52px; padding: 0 12px 0 14px; border-bottom: ${last ? 0 : 1}px solid ${t.line}">${icon(t, x.c, x.i, 30)}<div style="flex: 1 1 0; font: 600 16px/20px ${F.sans}">${x.n}</div>${x.link ? `<div style="display: flex; align-items: center; gap: 5px; font: 500 12px/16px ${F.sans}; color: ${t.ink2}">${ic('sync', 15, t.ink2, 2)}${x.link}</div>` : ''}<div style="font: 650 16px/20px ${F.sans}; color: ${t.ink2}; min-width: 14px; text-align: right">${x.k}</div>${ic('chev', 15, t.ink2, 2.2)}</div>`;
  return board({
    title: `Kante – Listen, ${m === 'light' ? 'hell' : 'dunkel'}`, root: `background: ${t.bg}; color: ${t.ink}; padding: 58px 20px 0; font-family: ${F.sans}`, body: `
${head(t, 1)}
<div style="display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 10px; margin-top: 16px">
${tile('Heute', 1, 'clock', t.today)}${tile('Überfällig', 1, 'warn', t.over)}${tile('Ohne Termin', 1, 'tray', t.ink2)}${tile('Alles', 16, 'list', t.accent)}
</div>
${sec(t, 'Meine Listen', 5)}
${card(t, LISTS.map((x, i) => lrow(x, i === LISTS.length - 1)).join(''))}
${entry(t)}
${tabs(t, 0)}`
  });
}

export function statistik(m) {
  const t = T[m];
  const max = 3, H = 96;
  const bars = WEEKS.map(([d, n], i) => `<div style="flex: 1 1 0; display: flex; flex-direction: column; align-items: center; justify-content: flex-end; gap: 5px"><div style="font: 700 12px/14px ${F.sans}; color: ${i === 0 ? t.accent : t.ink}">${n}</div><div style="width: 100%; height: ${(n / max) * H}px; background: ${i === 0 ? t.accent : t.raised}; clip-path: ${cut(0, 8, 0, 0)}"></div><div style="height: 16px; white-space: nowrap; font: 500 11px/14px ${F.sans}; color: ${t.ink2}">${i % 2 ? "" : d}</div></div>`).join('');
  const k = (n, v, c, g = 1) => `<div style="flex: ${g} 1 0; padding: 12px; background: ${t.surface}; clip-path: ${cut(0, 12, 0, 0)}"><div style="font: 800 26px/28px ${F.sans}; letter-spacing: -0.03em; color: ${c ?? t.ink}">${v}</div><div style="font: 500 12px/16px ${F.sans}; color: ${t.ink2}">${n}</div></div>`;
  return board({
    title: `Kante – Statistik, ${m === 'light' ? 'hell' : 'dunkel'}`, root: `background: ${t.bg}; color: ${t.ink}; padding: 58px 20px 0; font-family: ${F.sans}`, body: `
${head(t, null, 'Statistik')}
<section style="margin-top: 16px; padding: 16px; background: ${t.accent}; color: ${t.on}; clip-path: ${cut(0, 28, 0, 0)}">
  <div style="display: flex; align-items: flex-end; justify-content: space-between">
    <div style="font: 800 58px/52px ${F.sans}; letter-spacing: -0.05em">82 %</div>
    <div style="font: 600 14px/19px ${F.sans}; text-align: right; padding-right: 10px">9 von 11 Aufgaben<br>pünktlich erledigt</div>
  </div>
  <div style="display: flex; gap: 3px; margin-top: 16px">${Array.from({ length: 11 }, (_, i) => `<div style="flex: 1 1 0; height: 10px; background: ${i < 9 ? t.sand : 'transparent'}; box-shadow: inset 0 0 0 ${i < 9 ? 0 : 2}px ${t.sand}"></div>`).join('')}</div>
</section>
<div style="display: flex; gap: 10px; margin-top: 10px">${k('offen', 8)}${k('überfällig', 1, t.over)}${k('erledigt, 30 Tage', 6, null, 1.4)}</div>
${sec(t, 'Was auf dich zukommt', 'Termine pro Woche')}
${card(t, `<div style="display: flex; gap: 8px; align-items: flex-end; padding: 14px 14px 10px; height: 136px; box-sizing: content-box">${bars}</div>`)}
${sec(t, 'Nach Liste', 11)}
${card(t, `<div style="display: grid; grid-template-columns: 86px 1fr 14px; gap: 9px 10px; align-items: center; padding: 14px; font: 600 13px/16px ${F.sans}">${LISTS.slice(0, 4).map((x) => `<span>${x.n}</span><span style="height: 12px; width: ${(x.k / 4) * 100}%; background: ${t[x.c]}"></span><span style="text-align: right; color: ${t.ink2}">${x.k}</span>`).join('')}</div>`)}
${tabs(t, 2)}`
  });
}

// Widget „Ablaufende Zeit“
export const widgetS = (t) => `
<div style="position: relative; width: 158px; height: 158px; border-radius: 24px; overflow: hidden; background: ${t.accent}; color: ${t.on}">
  <svg aria-hidden="true" width="158" height="158" viewBox="0 0 158 158" style="position: absolute; inset: 0">
    <polygon points="0,0 158,0 158,12 89,79 158,146 158,158 0,158 0,146 69,79 0,12" fill="#ffffff" fill-opacity="0.14"></polygon>
    <polygon points="33,44 125,44 89,79 69,79" fill="${t.sand}"></polygon>
    <polygon points="79,92 158,114 158,158 0,158 0,114" fill="${t.sand}"></polygon>
    <rect x="77" y="78" width="4" height="18" fill="${t.sand}"></rect>
  </svg>
  <div style="position: absolute; left: 14px; bottom: 10px; color: #17152B"><div style="font: 800 34px/32px ${F.sans}; letter-spacing: -0.04em">9 Tage</div></div>
  <div style="position: absolute; left: 14px; top: 12px; right: 14px; font: 700 13px/16px ${F.sans}">Konzert Stadthalle</div>
</div>`;
export const widgetM = (t) => `
<div style="position: relative; width: 338px; height: 158px; box-sizing: border-box; padding: 16px; border-radius: 24px; overflow: hidden; background: ${t.surface}; color: ${t.ink}">
  <div style="font: 700 14px/18px ${F.sans}">Konzert Stadthalle</div>
  <div style="display: flex; align-items: flex-end; gap: 10px; margin-top: 8px"><span style="font: 800 50px/46px ${F.sans}; letter-spacing: -0.05em">9</span><span style="font: 700 15px/20px ${F.sans}">Tage</span><span style="margin-left: auto; font: 700 24px/28px ${F.sans}; letter-spacing: -0.01em; font-variant-numeric: tabular-nums; color: ${t.accent}">10:35:42</span></div>
  <div style="display: flex; gap: 3px; margin-top: 14px">${Array.from({ length: 30 }, (_, i) => `<div style="flex: 1 1 0; height: 28px; background: ${i < 9 ? t.sand : t.track}"></div>`).join('')}</div>
</div>`;

export function symbol() {
  const l = T.light, d = T.dark;
  return symbolBoard('Kante', 'kante', l.raised, l.ink, widgetS(l), widgetM(d), F.sans);
}

export function symbolBoard(name, key, bg, ink, ws, wm, font) {
  const r = (s) => Math.round(s * 0.2237);
  const app = (mode, s, ground) => `<div role="img" aria-label="App-Symbol ${name}" style="width: ${s}px; height: ${s}px; border-radius: ${r(s)}px; overflow: hidden; background: ${ground}">${svg(key, mode, s).replace('xmlns="http://www.w3.org/2000/svg" ', '').replace('<svg ', '<svg aria-hidden="true" style="display: block" ')}</div>`;
  return board({
    title: `${name} – Symbol und Widgets`, root: `background: ${bg}; color: ${ink}; padding: 64px 26px 0; font-family: ${font}`, body: `
<div style="display: flex; flex-direction: column; align-items: center">
  ${app('light', 212, 'transparent')}
  <div style="display: flex; gap: 22px; margin-top: 26px">${app('dark', 84, '#17171A')}${app('tinted', 84, '#000000')}${app('light', 60, 'transparent')}</div>
</div>
<div style="display: flex; flex-direction: column; gap: 22px; margin-top: 44px; align-items: flex-start">${ws}${wm}</div>`
  });
}
