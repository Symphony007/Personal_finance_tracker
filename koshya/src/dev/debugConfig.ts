/**
 * Global debug flag evaluated from __DEV__ or EXPO_PUBLIC_KOSHYA_DEBUG.
 * Maintained in an isolated module with zero external dependencies to prevent require cycles.
 */
export const IS_DEBUG = Boolean(__DEV__ || process.env.EXPO_PUBLIC_KOSHYA_DEBUG === '1');
