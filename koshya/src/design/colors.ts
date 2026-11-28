export const colors = {
  bg: '#0C0C0D',
  surface1: '#141416',
  surface2: '#1C1C1F',
  surface3: '#26262A',
  line: 'rgba(237,235,230,0.07)',
  lineStrong: 'rgba(237,235,230,0.14)',

  text1: '#EDEBE6',
  text2: '#A09E98',
  text3: '#6B6963', // hints only, never essential information

  accent: '#CDAA6A', // brass: one focal element per screen
  accentText: '#0C0C0D', // text on accent fills

  positive: '#8DB596', // muted sage
  negative: '#D98B73', // muted clay

  backdrop: 'rgba(0, 0, 0, 0.55)',
  transparent: 'transparent',

  // Glass tokens (translucent surfaces without blur)
  glass: 'rgba(28,28,31,0.84)',
  glassBorder: 'rgba(237,235,230,0.10)',
  glassHighlight: 'rgba(237,235,230,0.14)',
  glassPill: 'rgba(38,38,42,0.85)',

  // Chart tokens
  chartBar: 'rgba(237,235,230,0.22)',
  chartBarSelected: '#EDEBE6', // selected bar is plain white, NOT brass (matches text1)
  chartBaseline: 'rgba(237,235,230,0.07)', // matches line

  // Categories: desaturated, similar lightness. Tune by eye on a device.
  category: [
    '#8FA9C9',
    '#9DBF9F',
    '#C98F86',
    '#B3A2CC',
    '#7FB7B1',
    '#C9B98A',
    '#C99BB4',
    '#A3A6AD',
  ],
} as const;

export type ColorToken = Exclude<keyof typeof colors, 'category'>;
