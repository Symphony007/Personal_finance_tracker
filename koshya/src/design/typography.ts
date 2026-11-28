export const fonts = {
  serif: 'InstrumentSerif_400Regular',
  light: 'Geist_300Light',
  regular: 'Geist_400Regular',
  medium: 'Geist_500Medium',
} as const;

export const type = {
  display:   { fontFamily: fonts.serif,   fontSize: 40, lineHeight: 44 },
  hero:      { fontFamily: fonts.light,   fontSize: 48, lineHeight: 52 },
  title:     { fontFamily: fonts.serif,   fontSize: 32, lineHeight: 36 },
  pageTitle: { fontFamily: fonts.medium,  fontSize: 28, lineHeight: 34, letterSpacing: -0.5 },
  heading:   { fontFamily: fonts.medium,  fontSize: 20, lineHeight: 26 },
  body:      { fontFamily: fonts.regular, fontSize: 16, lineHeight: 24 },
  label:     { fontFamily: fonts.medium,  fontSize: 13, lineHeight: 18, letterSpacing: 0.2 },
  tabLabel:  { fontFamily: fonts.medium,  fontSize: 11, lineHeight: 14, letterSpacing: 0.2 },
  caption:   { fontFamily: fonts.regular, fontSize: 12, lineHeight: 16 },
  keypad:    { fontFamily: fonts.medium,  fontSize: 24, lineHeight: 30 },
} as const;

export type TypeVariant = keyof typeof type;
