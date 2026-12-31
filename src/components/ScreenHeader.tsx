import type { ReactNode } from 'react';
import { StyleSheet, Text, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';

import { brand } from '../config/brand';
import { colors, spacing } from '../theme';

type Props = { title: string; children?: ReactNode };

export function ScreenHeader({ title, children }: Props) {
  const insets = useSafeAreaInsets();
  return (
    <View style={[styles.container, { paddingTop: insets.top + spacing.md }]}>
      <Text style={styles.eyebrow}>{brand.appName.toUpperCase()}</Text>
      <Text style={styles.title} accessibilityRole="header">
        {title}
      </Text>
      {children}
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    backgroundColor: colors.primary,
    paddingHorizontal: spacing.xl,
    paddingBottom: spacing.lg,
    gap: 2,
  },
  eyebrow: { color: colors.secondary, fontSize: 12, fontWeight: '600', letterSpacing: 1 },
  title: { color: colors.onPrimary, fontSize: 28, fontWeight: '700' },
});
