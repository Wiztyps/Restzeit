// Abstufungen einer Farbe in OKLCH
import { ok } from './themes.mjs';
const s2l = (v) => (v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4));
export function toOk(hex) {
  const [r, g, b] = [1, 3, 5].map((i) => s2l(parseInt(hex.slice(i, i + 2), 16) / 255));
  const l = Math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b), m = Math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b), s = Math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
  const L = 0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s, A = 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s, B = 0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s;
  return [L, Math.hypot(A, B), ((Math.atan2(B, A) * 180) / Math.PI + 360) % 360];
}
/** Heller/dunkler (dL), Sättigung (cm), Farbton (dh) */
export const sh = (hex, dL = 0, cm = 1, dh = 0) => { const [L, C, h] = toOk(hex); return ok(Math.min(0.995, Math.max(0.02, L + dL)), C * cm, h + dh); };
export const at = (hex, L, cm = 1, dh = 0) => { const [, C, h] = toOk(hex); return ok(L, C * cm, h + dh); };
