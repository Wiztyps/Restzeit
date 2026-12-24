// Farbthemen: eine Quelle für Entwurf und App (gen_swift.mjs schreibt daraus die Swift-Tabelle)
const lin2srgb = (v) => (v <= 0.0031308 ? 12.92 * v : 1.055 * Math.pow(v, 1 / 2.4) - 0.055);
const srgb2lin = (v) => (v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4));
function oklch2lin(L, C, h) {
  const a = C * Math.cos((h * Math.PI) / 180), b = C * Math.sin((h * Math.PI) / 180);
  const l = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3, m = (L - 0.1055613458 * a - 0.0638541728 * b) ** 3, s = (L - 0.0894841775 * a - 1.291485548 * b) ** 3;
  return [4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s, -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s, -0.0041960863 * l - 0.7034186147 * m + 1.707614701 * s];
}
export function ok(L, C, h) {
  let c = C;
  for (let i = 0; i < 60; i++) {
    const rgb = oklch2lin(L, c, h);
    if (rgb.every((v) => v >= -0.0005 && v <= 1.0005)) return '#' + rgb.map((v) => Math.round(255 * Math.min(1, Math.max(0, lin2srgb(Math.min(1, Math.max(0, v)))))).toString(16).padStart(2, '0')).join('').toUpperCase();
    c *= 0.96;
  }
  return '#808080';
}
export const lum = (hex) => { const n = [1, 3, 5].map((i) => srgb2lin(parseInt(hex.slice(i, i + 2), 16) / 255)); return 0.2126 * n[0] + 0.7152 * n[1] + 0.0722 * n[2]; };
export const contrast = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p); return (x + 0.05) / (y + 0.05); };

// n: Ton der neutralen Flächen, nc: Sättigung, a: Leitfarbe [L, C, h], s: Zweitfarbe [L, C, h] (der „Sand“)
const DEF = {
  marine:  { de: 'Marine',  en: 'Navy',     n: 258, nc: 0.012, a: [0.375, 0.095, 257], s: [0.775, 0.125, 38] },
  tanne:   { de: 'Tanne',   en: 'Fir',      n: 150, nc: 0.012, a: [0.420, 0.080, 160], s: [0.840, 0.120, 74] },
  pflaume: { de: 'Pflaume', en: 'Plum',     n: 312, nc: 0.010, a: [0.400, 0.105, 312], s: [0.850, 0.115, 82] },
  graphit: { de: 'Graphit', en: 'Graphite', n: 255, nc: 0.004, a: [0.300, 0.012, 260], s: [0.865, 0.160, 90] }
};
export const IDS = Object.keys(DEF);
export const NAMES = Object.fromEntries(IDS.map((k) => [k, DEF[k].de]));
export const THEMES = Object.fromEntries(IDS.map((k) => {
  const { n, nc, a, s } = DEF[k];
  const grey = k === 'graphit';
  return [k, {
    light: {
      page: ok(0.957, nc, n), card: '#FFFFFF', raised: '#FFFFFF', fill: ok(0.917, nc * 1.25, n), line: ok(0.893, nc, n),
      ink: ok(0.225, nc * 1.8, n), ink2: ok(0.485, nc * 1.6, n),
      main: ok(...a), onMain: '#FFFFFF', main2: ok(a[0] + 0.075, a[1] * 0.92, a[2]), accent: ok(...a), onAccent: '#FFFFFF', soft: ok(0.932, Math.min(0.045, a[1] * 0.30), a[2]),
      sand: ok(...s), over: ok(0.520, 0.195, 26), good: ok(0.530, 0.120, 150)
    },
    dark: {
      page: ok(0.155, nc * 1.1, n), card: ok(0.222, nc * 1.3, n), raised: ok(0.375, nc * 1.5, n), fill: ok(0.275, nc * 1.5, n), line: ok(0.318, nc * 1.4, n),
      ink: ok(0.955, nc * 0.5, n), ink2: ok(0.735, nc * 1.3, n),
      main: grey ? ok(0.315, 0.012, 260) : ok(Math.min(0.42, a[0] * 0.90), a[1] * 0.86, a[2]), onMain: '#FFFFFF', main2: grey ? ok(0.385, 0.012, 260) : ok(Math.min(0.42, a[0] * 0.90) + 0.075, a[1] * 0.80, a[2]),
      accent: grey ? ok(...s) : ok(0.785, Math.min(0.125, a[1] * 0.95), a[2]), onAccent: grey ? '#1D1A05' : ok(0.185, 0.04, a[2]), soft: grey ? ok(0.325, 0.045, 90) : ok(0.300, Math.min(0.07, a[1] * 0.45), a[2]),
      sand: ok(...s), over: ok(0.735, 0.150, 24), good: ok(0.780, 0.130, 150)
    }
  }];
}));
if (process.argv[1].endsWith('themes.mjs')) {
  for (const k of IDS) for (const m of ['light', 'dark']) {
    const t = THEMES[k][m];
    const pairs = { 'ink/page': [t.ink, t.page], 'ink2/page': [t.ink2, t.page], 'ink2/card': [t.ink2, t.card], 'ink2/fill': [t.ink2, t.fill], 'accent/card': [t.accent, t.card], 'accent/page': [t.accent, t.page], 'accent/soft': [t.accent, t.soft], 'onMain/main': [t.onMain, t.main], 'sand/main': [t.sand, t.main], 'onAccent/accent': [t.onAccent, t.accent], 'over/card': [t.over, t.card], 'over/page': [t.over, t.page], 'good/card': [t.good, t.card] };
    const low = Object.entries(pairs).map(([n, p]) => [n, contrast(...p)]).filter(([, c]) => c < 4.5).map(([n, c]) => `${n} ${c.toFixed(2)}`);
    console.log(k.padEnd(8), m.padEnd(5), Object.values(t).join(' '), low.length ? 'NIEDRIG: ' + low.join(', ') : 'ok');
  }
}
