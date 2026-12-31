import { StyleSheet, Text, View } from 'react-native';

import { colors, spacing } from '../theme';
import { ScreenHeader } from './ScreenHeader';

export function Placeholder({ title, note }: { title: string; note: string }) {
  return (
    <View style={styles.screen}>
      <ScreenHeader title={title} />
      <Text style={styles.note}>{note}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: colors.background },
  note: { color: colors.textMuted, fontSize: 15, padding: spacing.xl },
});
