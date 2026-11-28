import { Easing } from 'react-native-reanimated';

export const duration = { fast: 120, base: 220, slow: 360 } as const;
export const splashHold = 1400;
export const easeOut = Easing.out(Easing.cubic);
export const spring = { damping: 20, stiffness: 220, mass: 1 } as const;
export const pressScale = 0.98;
export const disabledOpacity = 0.4;
