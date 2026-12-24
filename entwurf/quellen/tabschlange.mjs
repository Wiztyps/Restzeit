// Symbol für den Reiter „Schlange“ (App: TabSchlange.imageset). SF Symbols kennt keine Schlange.
const f = (n) => +n.toFixed(2);
// Reiter-Symbol: dieselbe Schlange wie in der Ansicht, auf 28 Punkte vereinfacht. Alles in einer Farbe, das Auge ist ausgespart.
export function glyph(o, c = '#000') {
  const { w, p, x0, x1, y0, L, rise, er, tongue = true, S = 28 } = o, r = p / 2, h = w / 2;
  const y1 = y0 + p, y2 = y1 + p, n = x1 + r - L + (o.hx ?? 0), e = n + L, by = y0 + h, top = by - w - rise, H = w + rise, px = n + L * 0.5;
  // Körper: Kopfzeile, Kehre links, Gerade, Kehre rechts, Schwanz
  const body = `M${f(n + 1)} ${y0}H${x0 + r}A${r} ${r} 0 0 0 ${x0 + r} ${y1}H${x1 + 0.4}`;
  // Schwanz: Halbkreis, dann spitz auslaufend
  const N = 40, len = o.tail ?? 17, turn = (o.deg ?? 172) * Math.PI / 180, ds = len / N, m = Math.max(0, len / (r * turn) - 1);
  let x = x1, y = y1, g = 0; const a = [], b = [];
  for (let i = 0; i <= N; i++) {
    const u = i / N, k = h * Math.cos(Math.PI / 2 * Math.max(0, (u - (o.keep ?? 0.25)) / (1 - (o.keep ?? 0.25)))) ** 0.8;
    a.push([x - Math.sin(g) * k, y + Math.cos(g) * k]); b.push([x + Math.sin(g) * k, y - Math.cos(g) * k]);
    const c = (1 - Math.min(1, (i + 0.5) / N)) ** m / r * ds; x += Math.cos(g + c / 2) * ds; y += Math.sin(g + c / 2) * ds; g += c;
  }
  const tail = 'M' + [...a, ...b.reverse()].map(([q, s]) => `${f(q)} ${f(s)}`).join('L') + 'Z';
  const head = `M${f(n)} ${f(by - w)}C${f(n + L * 0.16)} ${f(by - w)} ${f(n + L * 0.2)} ${f(top)} ${f(px)} ${f(top)}C${f(px + (e - px) * 0.62)} ${f(top)} ${f(e)} ${f(top + H * 0.3)} ${f(e)} ${f(top + H * 0.6)}C${f(e)} ${f(top + H * 0.86)} ${f(e - H * 0.2)} ${f(by)} ${f(e - H * 0.46)} ${f(by)}H${f(n)}Z`;
  const ex = n + L * 0.58, ey = top + H * 0.42, eye = `M${f(ex - er)} ${f(ey)}a${er} ${er} 0 1 0 ${2 * er} 0a${er} ${er} 0 1 0 ${-2 * er} 0Z`;
  const ty = top + H * 0.66, tg = tongue ? `<path d="M${f(e - 0.4)} ${f(ty)}h${o.tl ?? 1.7}l1.3 -1.1m-1.3 1.1l1.3 1.1" fill="none" stroke="${c}" stroke-width="${o.tw ?? 0.95}" stroke-linecap="round" stroke-linejoin="round"/>` : '';
  return `<path d="${body}" fill="none" stroke="${c}" stroke-width="${w}"/><path d="${tail}" fill="${c}"/><path d="${head}${eye}" fill="${c}" fill-rule="evenodd"/>${tg}`;
}
export const GLYPH = { w: 5, p: 7.6, x0: 2.5, x1: 20.2, y0: 7.6, L: 12.2, rise: 3, er: 1.5, tail: 19, deg: 176, keep: 0.35 };
