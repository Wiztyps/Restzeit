import { F, ic, board, D, LISTS, WEEKS } from './lib.mjs';
import { symbolBoard } from './v1_kante.mjs';

export const T = {
  light: { bg: '#FFFFFF', surface: '#FFFFFF', raised: '#EDEDED', hair: '#D0D0D0', ink: '#0B0B0B', ink2: '#5A5A5A', red: '#D41200', onRed: '#FFFFFF', gone: '#D6D6D6' },
  dark: { bg: '#0B0B0B', surface: '#0B0B0B', raised: '#1F1F1F', hair: '#3A3A3A', ink: '#F7F7F7', ink2: '#ABABAB', red: '#FF5446', onRed: '#0B0B0B', gone: '#3D3D3D' }
};
const S = (w, s, l, ls = '-0.02em') => `font: ${w} ${s}px/${l}px ${F.sans}; letter-spacing: ${ls}`;
const COL = 92;

const head = (t, act, title = 'Restzeit') => `
<header>
  <div style="display: flex; justify-content: space-between; align-items: flex-start"><h1 style="margin: 0 0 0 -3px; ${S(800, 48, 50, '-0.055em')}">${title}</h1><div style="text-align: right; ${S(700, 15, 18, '-0.01em')}"><span style="color: ${t.red}">22.12.</span><br>Di</div></div>
  ${act === null ? '' : `<div style="display: grid; grid-template-columns: ${COL}px 1fr 1fr 44px; margin-top: 10px; border-top: 3px solid ${t.ink}">${['Zeit', 'Listen', 'Alles'].map((n, i) => `<button style="appearance: none; border: 0; padding: 0; text-align: left; height: 44px; background: transparent; color: ${t.ink}; ${S(i === act ? 800 : 500, 16, 20, '-0.01em')}">${i === act ? `<span style="padding: 3px 7px 4px; margin-left: -7px; background: ${t.ink}; color: ${t.bg}">${n}</span>` : n}</button>`).join('')}<button aria-label="Suchen" style="appearance: none; border: 0; background: transparent; padding: 0; width: 44px; height: 44px; display: grid; place-items: center end">${ic('search', 22, t.ink, 2)}</button></div>`}
</header>`;

// ein Quadrat = ein Tag
const days = (t, d, total) => {
  if (d === null) return '';
  const n = Math.min(30, total);
  return `<div style="display: flex; gap: 2px; margin-top: 8px">${Array.from({ length: n }, (_, i) => `<span style="width: 5px; height: 9px; background: ${d < 0 ? t.red : i < d ? t.ink : t.gone}"></span>`).join('')}</div>`;
};
const box = (t) => `<button aria-label="Erledigen" style="appearance: none; border: 0; background: transparent; padding: 0; width: 44px; height: 44px; display: grid; place-items: center end; flex: none"><span style="display: block; width: 24px; height: 24px; box-sizing: border-box; border: 2.5px solid ${t.ink}"></span></button>`;
const row = (t, x, total, last) => `
<div style="display: grid; grid-template-columns: ${COL}px 1fr auto; align-items: start; padding: 10px 0 11px; border-bottom: ${last ? 0 : 1}px solid ${t.hair}">
  <div style="${x.d === null ? S(800, 46, 44, '-0.05em') : S(800, 46, 44, '-0.065em')}; color: ${x.d !== null && x.d <= 0 ? t.red : t.ink}; font-variant-numeric: tabular-nums">${x.d === null ? '–' : x.d < 0 ? '−' + -x.d : x.d}</div>
  <div style="min-width: 0; padding-top: 3px"><div style="${S(700, 17, 20, '-0.02em')}; white-space: nowrap; overflow: hidden; text-overflow: ellipsis">${x.t}</div><div style="${S(500, 13, 17, '0')}; color: ${t.ink2}">${x.m}${x.l ? ', ' + x.l : ''}</div>${days(t, x.d, total)}</div>
  ${x.ev ? '<div style="width: 8px"></div>' : box(t)}
</div>`;
const sec = (t, name, n, c) => `<div style="display: grid; grid-template-columns: ${COL}px 1fr auto; border-top: 3px solid ${c ?? t.ink}; padding-top: 6px; margin-top: 6px; ${S(700, 13, 16, '0')}; color: ${c ?? t.ink}"><span>${n}</span><span>${name}</span></div>`;
const entry = (t) => `
<div style="position: absolute; left: 0; right: 0; bottom: 76px; height: 52px; display: flex; background: ${t.ink}">
  <button style="appearance: none; border: 0; flex: 1 1 0; padding: 0 20px; text-align: left; background: transparent; color: ${t.bg}; ${S(700, 17, 20, '-0.01em')}">Neuer Eintrag</button>
  <button aria-label="Einsprechen" style="appearance: none; border: 0; padding: 0; width: 60px; display: grid; place-items: center; background: ${t.red}">${ic('mic', 23, t.onRed, 2.2)}</button>
</div>`;
const tabs = (t, act) => `
<nav style="position: absolute; left: 0; right: 0; bottom: 0; height: 76px; box-sizing: border-box; padding: 0 20px; display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 12px; background: ${t.bg}">
${['Übersicht', 'Kalender', 'Statistik', 'Mehr'].map((n, k) => `<button style="appearance: none; border: 0; border-top: 6px solid ${k === act ? t.red : t.bg}; padding: 6px 0 0; text-align: left; height: 48px; background: transparent; color: ${k === act ? t.ink : t.ink2}; ${S(k === act ? 800 : 600, 15, 20, '-0.01em')}">${n}</button>`).join('')}
</nav>`;
const root = (t) => `background: ${t.bg}; color: ${t.ink}; padding: 56px 20px 0; font-family: ${F.sans}`;

export function zeit(m) {
  const t = T[m];
  return board({
    title: `Raster – Zeit, ${m === 'light' ? 'hell' : 'dunkel'}`, root: root(t), body: `
${head(t, 0)}
${sec(t, 'Neu angelegt', 1)}
${row(t, D.fresh, 0, true)}
${sec(t, 'Überfällig', 1, t.red)}
${row(t, D.filter, 3, true)}
${sec(t, 'Heute', 1)}
${row(t, D.plants, 7, true)}
${sec(t, 'Nächste 30 Tage', 3)}
${row(t, D.concert, 30)}
${row(t, D.smoke, 30, true)}
${entry(t)}
${tabs(t, 0)}`
  });
}
export function listen(m) {
  const t = T[m];
  const tile = (n, k, c, b) => `<button style="appearance: none; border: 0; ${b}; text-align: left; padding: 10px 0 10px; background: transparent; color: ${c}"><span style="display: block; ${S(800, 46, 44, '-0.06em')}">${k}</span><span style="display: block; ${S(600, 14, 18, '0')}">${n}</span></button>`;
  const lrow = (x, i) => `<div style="display: grid; grid-template-columns: ${COL}px 1fr auto 20px; align-items: center; height: 54px; border-bottom: ${i === LISTS.length - 1 ? 0 : 1}px solid ${t.hair}"><span style="${S(800, 28, 30, '-0.05em')}">${x.k}</span><span style="display: flex; align-items: center; gap: 10px; ${S(700, 17, 20, '-0.02em')}">${ic(x.i, 20, t.ink, 2)}${x.n}</span><span style="display: flex; align-items: center; gap: 5px; ${S(500, 13, 16, '0')}; color: ${t.ink2}">${x.link ? ic('sync', 14, t.ink2, 2) + x.link : ''}</span><span style="display: grid; place-items: center end">${ic('chev', 14, t.ink2, 2.4)}</span></div>`;
  return board({
    title: `Raster – Listen, ${m === 'light' ? 'hell' : 'dunkel'}`, root: root(t), body: `
${head(t, 1)}
<div style="display: grid; grid-template-columns: ${COL}px 1fr 1fr 1fr; border-top: 1px solid ${t.hair}">${tile('Heute', 1, t.red, '')}${tile('Überfällig', 1, t.red, '')}${tile('Kein Datum', 1, t.ink, '')}${tile('Alles', 16, t.ink, '')}</div>
<div style="height: 14px"></div>
${sec(t, 'Meine Listen', 5)}
${LISTS.map(lrow).join('')}
${entry(t)}
${tabs(t, 0)}`
  });
}
export function statistik(m) {
  const t = T[m];
  const bars = WEEKS.map(([d, n], i) => `<div style="flex: 1 1 0; display: flex; flex-direction: column; justify-content: flex-end; gap: 4px"><div style="display: flex; flex-direction: column; justify-content: flex-end; gap: 4px; height: 96px">${Array.from({ length: n }, () => `<span style="display: block; height: 28px; background: ${i === 0 ? t.red : t.ink}"></span>`).join('')}</div><div style="height: 16px; white-space: nowrap; ${S(600, 12, 15, '0')}; color: ${t.ink2}">${i % 2 ? "" : d}</div></div>`).join('');
  const cell = (n, v, c) => `<div style="padding-top: 6px"><div style="${S(800, 40, 40, '-0.06em')}; color: ${c ?? t.ink}">${v}</div><div style="${S(600, 13, 17, '0')}; color: ${t.ink2}">${n}</div></div>`;
  return board({
    title: `Raster – Statistik, ${m === 'light' ? 'hell' : 'dunkel'}`, root: root(t), body: `
${head(t, null, 'Statistik')}
<section style="border-top: 3px solid ${t.ink}; margin-top: 10px; padding-top: 6px">
  <div style="${S(800, 122, 106, '-0.08em')}; margin-left: -7px">82<span style="font-size: 58px; letter-spacing: -0.04em"> %</span></div>
  <div style="display: grid; grid-template-columns: 1fr auto; align-items: center; margin-top: 8px"><span style="${S(700, 16, 20, '-0.01em')}">9 von 11 pünktlich</span><span style="display: flex; gap: 3px">${Array.from({ length: 11 }, (_, i) => `<span style="width: 9px; height: 9px; background: ${i < 9 ? t.ink : t.red}"></span>`).join('')}</span></div>
</section>
<div style="display: grid; grid-template-columns: ${COL}px 1fr 1fr; border-top: 1px solid ${t.hair}; margin-top: 14px">${cell('offen', 8)}${cell('überfällig', 1, t.red)}${cell('erledigt, 30 Tage', 6)}</div>
<div style="height: 12px"></div>
${sec(t, 'Was auf dich zukommt, pro Woche', 15)}
<div style="display: flex; gap: 6px; margin-top: 6px">${bars}</div>
<div style="height: 8px"></div>
${sec(t, 'Nach Liste', 11)}
<div style="display: grid; grid-template-columns: ${COL}px 1fr; gap: 8px 0; margin-top: 8px; ${S(600, 14, 16, '0')}">${LISTS.slice(0, 4).map((x) => `<span>${x.n}</span><span style="display: flex; gap: 4px">${Array.from({ length: x.k }, () => `<span style="width: 40px; height: 15px; background: ${t.ink}"></span>`).join('')}</span>`).join('')}</div>
<div style="height: 8px"></div>
${sec(t, 'Oft zu spät', 1)}
<div style="display: grid; grid-template-columns: ${COL}px 1fr; align-items: baseline; margin-top: 5px"><span style="${S(800, 26, 28, '-0.05em')}">2/6</span><span style="${S(700, 16, 20, '-0.02em')}">Pflanzen gießen <span style="font-weight: 500; font-size: 13px; letter-spacing: 0; color: ${t.ink2}">im Schnitt 1 Tag</span></span></div>
${tabs(t, 2)}`
  });
}
export const widgetS = (t) => `
<div style="position: relative; width: 158px; height: 158px; box-sizing: border-box; padding: 13px 14px; border-radius: 24px; overflow: hidden; background: ${t.bg}; color: ${t.ink}">
  <div style="${S(700, 14, 17, '-0.02em')}">Konzert Stadthalle</div>
  <div style="${S(800, 74, 62, '-0.07em')}; margin: 8px 0 0 -4px">9</div>
  <div style="display: flex; flex-wrap: wrap; gap: 3px; margin-top: 11px">${Array.from({ length: 30 }, (_, i) => `<span style="width: 10px; height: 10px; background: ${i < 8 ? t.ink : i === 8 ? t.red : t.gone}"></span>`).join('')}</div>
</div>`;
export const widgetM = (t) => `
<div style="position: relative; width: 338px; height: 158px; box-sizing: border-box; padding: 14px 18px; border-radius: 24px; overflow: hidden; background: ${t.bg}; color: ${t.ink}">
  <div style="display: flex; justify-content: space-between; ${S(700, 15, 18, '-0.02em')}"><span>Konzert Stadthalle</span><span style="color: ${t.ink2}; font-weight: 500">31.12., 20:00</span></div>
  <div style="display: grid; grid-template-columns: 74px 1fr; align-items: end; margin-top: 8px"><span style="${S(800, 78, 64, '-0.07em')}; margin-left: -4px">9</span><span style="${S(700, 32, 32, '-0.04em')}; font-variant-numeric: tabular-nums; color: ${t.red}">10:35:42</span></div>
  <div style="display: flex; gap: 3px; margin-top: 14px">${Array.from({ length: 30 }, (_, i) => `<span style="flex: 1 1 0; height: 22px; background: ${i < 8 ? t.ink : i === 8 ? t.red : t.gone}"></span>`).join('')}</div>
</div>`;
export const symbol = () => symbolBoard('Raster', 'raster', '#E2E2E2', T.light.ink, widgetS(T.light), widgetM(T.dark), F.sans);
