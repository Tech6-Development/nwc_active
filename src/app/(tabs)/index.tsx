import { useEffect, useState } from 'react';
import { FlatList, StyleSheet, Text, View } from 'react-native';

import { ScreenHeader } from '../../components/ScreenHeader';
import { supabase } from '../../lib/supabase';
import { colors, radius, spacing } from '../../theme';

type UpcomingEvent = {
  id: string;
  starts_at: string;
  title: string | null;
  opponent: string | null;
  home_away: string | null;
  teams: { name: string } | null;
};

export default function UpcomingScreen() {
  const [events, setEvents] = useState<UpcomingEvent[]>([]);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    supabase
      .from('events')
      .select('id, starts_at, title, opponent, home_away, teams(name)')
      .gte('starts_at', new Date().toISOString())
      .order('starts_at')
      .then(({ data, error: queryError }) => {
        if (queryError) setError(queryError.message);
        else setEvents(data ?? []);
      });
  }, []);

  return (
    <View style={styles.screen}>
      <ScreenHeader title="Upcoming" />
      {error ? <Text style={styles.error}>{error}</Text> : null}
      <FlatList
        data={events}
        keyExtractor={(item) => item.id}
        contentContainerStyle={styles.list}
        renderItem={({ item }) => (
          <View style={styles.card}>
            <Text style={styles.team}>{item.teams?.name}</Text>
            <Text style={styles.title}>
              {item.title ?? `${item.home_away === 'away' ? 'at' : 'vs'} ${item.opponent ?? 'TBA'}`}
            </Text>
            <Text style={styles.when}>
              {new Date(item.starts_at).toLocaleString([], {
                weekday: 'short',
                month: 'short',
                day: 'numeric',
                hour: 'numeric',
                minute: '2-digit',
              })}
            </Text>
          </View>
        )}
        ListEmptyComponent={<Text style={styles.empty}>No upcoming events.</Text>}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: colors.background },
  list: { padding: spacing.lg, gap: spacing.md },
  card: {
    backgroundColor: colors.surface,
    borderColor: colors.border,
    borderWidth: 1,
    borderRadius: radius.md,
    padding: spacing.lg,
    gap: 4,
  },
  team: { color: colors.primary, fontSize: 12, fontWeight: '600' },
  title: { color: colors.text, fontSize: 16, fontWeight: '600' },
  when: { color: colors.textMuted, fontSize: 13 },
  empty: { color: colors.textMuted, padding: spacing.xl },
  error: { color: colors.danger, padding: spacing.lg },
});
