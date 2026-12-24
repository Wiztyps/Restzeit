// Die Schlange als Liste. Alle Maße hängen an vier Zahlen; die App (SnakeScreen.swift) rechnet genauso.
export const M = { margin: 16, width: 64, pitch: 92, beads: 48 };
const f = (n) => +n.toFixed(2);
export const R = M.pitch / 2, INSET = M.margin + M.width / 2 + R;
/** Raute, immer aufrecht. */
export const spot = (x, y, fill, s = 9) => `<rect x="${f(x - s)}" y="${f(y - s)}" width="${2 * s}" height="${2 * s}" rx="2.5" transform="rotate(45 ${f(x)} ${f(y)})" fill="${fill}"></rect>`;

/** Kopf: unten eben wie der Körper, damit der Abstand zur nächsten Zeile gleich bleibt; der Scheitel steht darüber hinaus. */
export function head(end, y, v = {}) {
  const L = v.L ?? 138, rise = v.rise ?? 24, h = M.width / 2, H = M.width + rise, x = end - L, by = y + h, top = by - H, px = x + L * (v.c ?? 0.5);
  return { x, top, by, H, L, end, path: `M${f(x)} ${by - M.width}C${f(x + L * 0.16)} ${by - M.width} ${f(x + L * 0.2)} ${top} ${f(px)} ${top}C${f(px + (end - px) * 0.62)} ${top} ${end} ${f(top + H * 0.3)} ${end} ${f(top + H * 0.62)}C${end} ${f(top + H * 0.86)} ${f(end - H * 0.2)} ${by} ${f(end - H * 0.46)} ${by}H${f(x)}Z` };
}
/** Mittellinie ab dem Hals: eine Gerade je Zeile, dazwischen Halbkreise. */
export function centre(from, y0, rows, W = 390) {
  let d = `M${f(from)} ${y0}H${INSET}`;
  for (let i = 1; i <= rows; i++) {
    const y = y0 + i * M.pitch, right = i % 2 === 1;      // Zeile 1 läuft nach rechts
    d += right ? `A${R} ${R} 0 0 0 ${INSET} ${y}H${W - INSET}` : `A${R} ${R} 0 0 1 ${W - INSET} ${y}H${INSET}`;
  }
  return d;
}
/** Schwanz: übernimmt in der Mitte der Kehre. Die Krümmung nimmt von dort stetig ab, die Breite auch: kein Knick, keine Beule. */
export function tail(y, right, W = 390, o = {}) {
  const sg = right ? 1 : -1, len = o.len ?? 240, turn = ((o.deg ?? 110) * Math.PI) / 180, N = 80, ds = len / N, m = len / (R * turn) - 1;
  let x = right ? W - INSET + R : INSET - R, q = y + R, g = Math.PI / 2;      // Richtung: senkrecht nach unten
  const a = [], b = [];
  for (let i = 0; i <= N; i++) {
    const u = i / N, h = (M.width / 2) * Math.cos((Math.PI / 2) * u) ** (o.p ?? 1.1);
    a.push([x - sg * Math.sin(g) * h, q + Math.cos(g) * h]); b.push([x + sg * Math.sin(g) * h, q - Math.cos(g) * h]);
    const mid = g + ((1 - (i + 0.5) / N > 0 ? (1 - (i + 0.5) / N) ** m : 0) / R) * ds * 0.5;
    x += sg * Math.cos(mid) * ds; q += Math.sin(mid) * ds; g += ((1 - Math.min(1, (i + 0.5) / N)) ** m / R) * ds;
  }
  return 'M' + [...a, ...b.reverse()].map(([c, d]) => `${f(c)} ${f(d)}`).join('L') + 'Z';
}
/** Rauten: eine je Kehre, am Hals in gleichem Abstand entlang des Körpers bis zum Kopf. */
export function beads(y0, bends, until, W = 390, neck = true) {
  const out = [];
  for (let i = 0; i < bends; i++) out.push([i % 2 === 0 ? INSET - R : W - INSET + R, y0 + (i + 0.5) * M.pitch]);
  if (!neck) return out;
  const g = M.beads / R, quarter = (Math.PI / 2) * R;
  out.push([INSET - R * Math.cos(g), y0 + R - R * Math.sin(g)]);
  for (let s = 2 * M.beads - quarter; INSET + s <= until; s += M.beads) out.push([INSET + s, y0]);
  return out;
}
