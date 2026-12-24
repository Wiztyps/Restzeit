// Gemeinsame Bausteine für die Entwürfe
export const F = {
  sans: "Inter, -apple-system, 'Helvetica Neue', Arial, sans-serif",
  arch: "Archivo, 'Arial Narrow', Arial, sans-serif",
  mono: "'Geist Mono', ui-monospace, Menlo, Consolas, monospace",
  round: "Nunito, ui-rounded, 'Arial Rounded MT Bold', sans-serif"
};

const P = {
  check2: 'M4 7L6 9L9.5 5.5M12.5 7H20M4 16.5L6 18.5L9.5 15M12.5 16.5H20',
  calendar: 'M4 5H20V20H4ZM4 10H20M8 3V7M16 3V7',
  chart: 'M4 20V11H8V20ZM10 20V4H14V20ZM16 20V14H20V20Z',
  sliders: 'M4 7H7M12 7H20M4 17H12M17 17H20M7 4.5H12V9.5H7ZM12 14.5H17V19.5H12Z',
  plus: 'M12 5V19M5 12H19',
  mic: 'M9 3H15V13H9ZM5 11V15L8 18H16L19 15V11M12 18V21',
  check: 'M5 12L10 17L19 7',
  drop: 'M12 3L18 12V16L15 20H9L6 16V12Z',
  leaf: 'M5 19V11L11 5H19V13L13 19ZM5 19L13 11',
  note: 'M9 17V6L19 4V15M5 16H9V20H5ZM15 14H19V18H15Z',
  alarm: 'M4 8H20V13H4ZM8 13V16H16V13M10 20H14',
  gift: 'M4 11H20V20H4ZM3 7H21V11H3ZM12 7V20M8 3L12 7L16 3',
  umbrella: 'M3 12L12 4L21 12ZM12 12V20H16',
  house: 'M4 11L12 4L20 11V20H4ZM10 20V14H14V20',
  heart: 'M12 20L4 12V8L7 5H10L12 7L14 5H17L20 8V12Z',
  euro: 'M18 6L15 4H11L7 8V16L11 20H15L18 18M4 10H14M4 14H13',
  car: 'M3 13L6 7H18L21 13V18H3ZM3 13H21M6 18V20H9V18M15 18V20H18V18',
  cross: 'M9 4H15V9H20V15H15V20H9V15H4V9H9Z',
  list: 'M9 6H20M9 12H20M9 18H20M4 6H5M4 12H5M4 18H5',
  tray: 'M4 13L7 5H17L20 13V19H4ZM4 13H9L10 16H14L15 13H20',
  sync: 'M4 10L8 6H18V11M20 14L16 18H6V13',
  flag: 'M6 21V4H18L15 8L18 12H6',
  clock: 'M8 3H16L21 8V16L16 21H8L3 16V8ZM12 7V12L15 15',
  warn: 'M12 4L21 20H3ZM12 10V14M12 17V17.4',
  brief: 'M3 8H21V19H3ZM9 8V5H15V8M3 13H21',
  search: 'M8 4H13L17 8V13L13 17H8L4 13V8ZM15 15L20 20',
  pin: 'M8 3H16M10 3V10L7 13H17L14 10V3M12 13V21',
  chev: 'M9 5L16 12L9 19',
  chevD: 'M5 9L12 16L19 9',
  bike: 'M4 17L9 8H15L20 17M9 8L13 17H4M7 5H11',
  star: 'M12 3L14.6 9H21L16 13.4L18 20L12 16L6 20L8 13.4L3 9H9.4Z',
  cup: 'M5 8H16V15L13 19H8L5 15ZM16 10H20V14H16',
  film: 'M4 5H20V19H4ZM4 9H20M4 15H20M9 5V9M15 5V9M9 15V19M15 15V19',
  pizza: 'M4 6H20L12 21ZM9 10H10M13 13H14',
  bed: 'M3 19V6M3 15H21V19M21 15V11H10V15M5 11H7',
  tent: 'M3 20L12 4L21 20ZM12 12L8 20H16Z',
  snake: 'M4 18H14V13H6V6H16',
  doc: 'M6 3H14L19 8V21H6ZM14 3V8H19M9 13H16M9 17H16',
  people: 'M5 20V15H12V20M7 7H10V11H7ZM14 19V14H20V19M15 6H18V10H15Z'
};
export const ic = (n, size = 22, color = 'currentColor', sw = 1.8) =>
  `<svg aria-hidden="true" width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="${color}" stroke-width="${sw}" stroke-linejoin="miter" stroke-linecap="square" style="display: block; flex: none"><path d="${P[n]}"></path></svg>`;

export const cut = (tl = 0, tr = 0, br = 0, bl = 0) =>
  `polygon(${tl}px 0, calc(100% - ${tr}px) 0, 100% ${tr}px, 100% calc(100% - ${br}px), calc(100% - ${br}px) 100%, ${bl}px 100%, 0 calc(100% - ${bl}px), 0 ${tl}px)`;

const GF = 'https://fonts.googleapis.com/css2?family=Archivo:wdth,wght@62..125,400..900&amp;family=Geist+Mono:wght@400..700&amp;family=Inter:wght@400..900&amp;family=Nunito:wght@600..900&amp;display=swap';

/** `logik`: Klassenrumpf für bedienbare Tafeln, sonst steht die Tafel still. */
export function board({ title, w = 390, h = 844, root, body, logik = 'renderVals() {\nreturn {};\n}' }) {
  return `<!doctype html>
<html lang="de">
<head>
<meta charset="utf-8">
<title>${title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link rel="stylesheet" href="${GF}">
<style>
body{margin:0}
a{color:inherit}a:hover{color:inherit}
</style>
</helmet>
<div style="position: relative; width: ${w}px; height: ${h}px; box-sizing: border-box; overflow: hidden; ${root}">
${body}
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{"$preview":{"width":${w},"height":${h}}}'>
class Component extends DCLogic {
${logik}
}
</script>
</body>
</html>
`;
}

// Einträge für alle Varianten gleich, damit der Vergleich fair ist (Beispieldaten der App)
export const D = {
  fresh: { t: 'Fahrrad zur Werkstatt', m: 'Ohne Termin', l: 'Persönlich', c: 'per', i: 'bike', d: null },
  filter: { t: 'Wasserfilter wechseln', m: 'Sa., 19. Dez.', r: '2 Monate nach Erledigung', l: 'Haushalt', c: 'hau', i: 'drop', d: -3, p: 0 },
  plants: { t: 'Pflanzen gießen', m: 'Wöchentlich', l: 'Haushalt', c: 'hau', i: 'leaf', d: 0, p: 0.06 },
  concert: { t: 'Konzert Stadthalle', m: 'Do., 31. Dez., 20:00', l: '', c: 'per', i: 'note', d: 9, p: 0.3, ev: true },
  smoke: { t: 'Rauchmelder testen', m: 'So., 3. Jan.', r: 'Jährlich', l: 'Haushalt', c: 'hau', i: 'alarm', d: 12, p: 0.4 },
  anna: { t: 'Geburtstag Anna', m: 'Do., 14. Jan.', r: 'Jährlich', l: 'Persönlich', c: 'per', i: 'gift', d: 23, p: 0.76, ev: true }
};
export const LISTS = [
  { n: 'Persönlich', c: 'per', i: 'heart', k: 4 },
  { n: 'Haushalt', c: 'hau', i: 'house', k: 3, link: 'Erinnerungen' },
  { n: 'Finanzen', c: 'fin', i: 'euro', k: 2 },
  { n: 'Auto', c: 'aut', i: 'car', k: 1 },
  { n: 'Familie', c: 'fam', i: 'calendar', k: 5, link: 'Kalender' }
];
export const WEEKS = [['21.12.', 3], ['28.12.', 2], ['4.1.', 2], ['11.1.', 1], ['18.1.', 3], ['25.1.', 1], ['1.2.', 2], ['8.2.', 1]];
