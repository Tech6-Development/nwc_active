import { router } from 'expo-router';
import { Pressable, StyleSheet, Text, View } from 'react-native';

import { ScreenHeader } from '../../components/ScreenHeader';
import { useAuth } from '../../lib/auth';
import { supabase } from '../../lib/supabase';
import { colors, radius, spacing } from '../../theme';

export default function SettingsScreen() {
  const { session } = useAuth();

  return (
    <View style={styles.screen}>
      <ScreenHeader title="Settings" />
      <View style={styles.body}>
        {session ? (
          <>
            <Text style={styles.text}>Signed in as {session.user.email}</Text>
            <Pressable
              style={styles.button}
              onPress={() => supabase.auth.signOut()}
              accessibilityRole="button"
            >
              <Text style={styles.buttonText}>Sign out</Text>
            </Pressable>
          </>
        ) : (
          <Pressable
            style={styles.button}
            onPress={() => router.push('/sign-in')}
            accessibilityRole="button"
          >
            <Text style={styles.buttonText}>Sign in</Text>
          </Pressable>
        )}
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: colors.background },
  body: { padding: spacing.xl, gap: spacing.md },
  text: { color: colors.text, fontSize: 15 },
  button: {
    height: 48,
    borderRadius: radius.sm,
    backgroundColor: colors.primary,
    alignItems: 'center',
    justifyContent: 'center',
  },
  buttonText: { color: colors.onPrimary, fontSize: 16, fontWeight: '600' },
});
