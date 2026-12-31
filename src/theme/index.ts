import { brand } from '../config/brand';

export const colors = {
  ...brand.colors,
  background: '#F4F4F5',
  surface: '#FFFFFF',
  border: '#E4E4E7',
  text: '#18181B',
  textMuted: '#52525B',
  onPrimary: '#FFFFFF',
  danger: '#B42318',
} as const;

export const spacing = { xs: 4, sm: 8, md: 12, lg: 16, xl: 24 } as const;
export const radius = { sm: 8, md: 12, lg: 16 } as const;
