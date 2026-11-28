export const isValidEmail = (v: string) => /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(v.trim());
export const isValidPassword = (v: string) => v.length >= 8;
export const isValidName = (v: string) => v.trim().length >= 2;
