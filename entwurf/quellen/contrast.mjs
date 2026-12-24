import * as v1 from './v1_kante.mjs'; import * as v2 from './v2_blaupause.mjs'; import * as v3 from './v3_messwerk.mjs'; import * as v4 from './v4_abfahrt.mjs'; import * as v5 from './v5_raster.mjs'; import * as v6 from './v6_arbeit.mjs'; import * as v7 from './v7_hannah.mjs';
const lum = (h) => { const c = [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16) / 255).map((v) => v <= .03928 ? v / 12.92 : ((v + .055) / 1.055) ** 2.4); return .2126 * c[0] + .7152 * c[1] + .0722 * c[2]; };
const cr = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p); return (x + .05) / (y + .05); };
const pairs = { kante: [v1.T, [['ink2', 'bg'], ['ink2', 'surface'], ['ink2', 'raised'], ['accent', 'bg'], ['accent', 'surface'], ['on', 'accent'], ['over', 'surface'], ['over', 'bg'], ['today', 'surface'], ['today', 'bg'], ['done', 'surface']]],
  blaupause: [v2.T, [['ink2', 'bg'], ['ink2', 'surface'], ['accent', 'bg'], ['over', 'bg'], ['over', 'surface'], ['bg', 'ink']]],
  messwerk: [v3.T, [['ink2', 'bg'], ['ink2', 'surface'], ['ink2', 'raised'], ['accent', 'surface'], ['over', 'surface'], ['onFill', 'fill'], ['lcdHot', 'lcd']]],
  abfahrt: [v4.T, [['ink2', 'bg'], ['ink2', 'surface'], ['ink2', 'raised'], ['over', 'bg'], ['over', 'surface'], ['onFill', 'fill'], ['navInk', 'nav'], ['flapOver', 'flapU']]],
  raster: [v5.T, [['ink2', 'bg'], ['red', 'bg'], ['onRed', 'red']]],
  arbeit: [v6.T, [['ink2', 'bg'], ['ink2', 'surface'], ['accent', 'surface'], ['accent', 'bg'], ['on', 'accent'], ['over', 'surface']]],
  hannah: [v7.T, [['ink2', 'bg'], ['ink2', 'surface'], ['pink', 'surface'], ['pink', 'bg'], ['on', 'pink'], ['ink', 'soft'], ['ink', 'raised']]] };
for (const [n, [T, ps]] of Object.entries(pairs)) for (const m of ['light', 'dark']) { const bad = ps.map(([a, b]) => [a, b, cr(T[m][a], T[m][b])]).filter((x) => x[2] < 4.5); console.log(n, m, bad.length ? bad.map((x) => `${x[0]}/${x[1]} ${x[2].toFixed(2)}`).join(', ') : 'ok'); }
