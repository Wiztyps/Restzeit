// Zweite Farbe des Spielmodus: Marine wie im Farbthema, im Dunkeln etwas heller, damit sich der Körper abhebt.
// `faded` ist der erledigte Teil der Schlange.
import { THEMES } from './themes.mjs';
const { light, dark } = THEMES.marine;
export const HM = {
  light: { ...light, faded: '#B3C7E3' },
  dark: { ...dark, main: '#27528C', main2: '#3F6CA8', faded: '#2A3C57' }
};
