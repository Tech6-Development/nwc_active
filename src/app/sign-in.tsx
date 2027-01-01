import { router } from 'expo-router';
import { useState } from 'react';
import { Pressable, StyleSheet, Text, TextInput, View } from 'react-native';

import { supabase } from '../lib/supabase';
import { colors, radius, spacing } from '../theme';

export default function SignInScreen() {
  const [email, setEmail] = useState('');
  const [code, setCode] = useState('');
  const [step, setStep] = useState<'email' | 'code'>('email');
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState<string | null>(null);

  const cleanEmail = email.trim().toLowerCase();

  async function sendCode() {
    setBusy(true);
    setMessage(null);
    const { error } = await supabase.auth.signInWithOtp({ email: cleanEmail });
    setBusy(false);
    if (error) setMessage(error.message);
    else setStep('code');
  }

  async function verifyCode() {
    setBusy(true);
    setMessage(null);
    const { error } = await supabase.auth.verifyOtp({
      email: cleanEmail,
      token: code.trim(),
      type: 'email',
    });
    setBusy(false);
    if (error) setMessage(error.message);
    else router.back();
  }

  return (
    <View style={styles.screen}>
      <Text style={styles.title} accessibilityRole="header">
        Sign in
      </Text>

      {step === 'email' ? (
        <>
          <Text style={styles.label}>Email</Text>
          <TextInput
            style={styles.input}
            value={email}
            onChangeText={setEmail}
            placeholder="you@example.com"
            keyboardType="email-address"
            autoCapitalize="none"
            autoComplete="email"
            textContentType="emailAddress"
            accessibilityLabel="Email"
          />
          <Pressable
            style={[styles.button, (busy || !cleanEmail) && styles.disabled]}
            onPress={sendCode}
            disabled={busy || !cleanEmail}
            accessibilityRole="button"
          >
            <Text style={styles.buttonText}>{busy ? 'Sending…' : 'Email me a code'}</Text>
          </Pressable>
        </>
      ) : (
        <>
          <Text style={styles.hint}>We sent a 6-digit code to {cleanEmail}.</Text>
          <Text style={styles.label}>Code</Text>
          <TextInput
            style={styles.input}
            value={code}
            onChangeText={setCode}
            placeholder="123456"
            keyboardType="number-pad"
            autoComplete="one-time-code"
            textContentType="oneTimeCode"
            accessibilityLabel="Sign-in code"
          />
          <Pressable
            style={[styles.button, (busy || code.trim().length < 6) && styles.disabled]}
            onPress={verifyCode}
            disabled={busy || code.trim().length < 6}
            accessibilityRole="button"
          >
            <Text style={styles.buttonText}>{busy ? 'Checking…' : 'Sign in'}</Text>
          </Pressable>
          <Pressable onPress={() => setStep('email')} accessibilityRole="button">
            <Text style={styles.link}>Use a different email</Text>
          </Pressable>
        </>
      )}

      {message ? <Text style={styles.error}>{message}</Text> : null}
    </View>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: colors.background, padding: spacing.xl, gap: spacing.md },
  title: { color: colors.text, fontSize: 28, fontWeight: '700', marginTop: spacing.xl },
  label: { color: colors.text, fontSize: 13, fontWeight: '600' },
  hint: { color: colors.textMuted, fontSize: 15 },
  input: {
    height: 48,
    borderWidth: 1,
    borderColor: colors.border,
    borderRadius: radius.sm,
    backgroundColor: colors.surface,
    paddingHorizontal: spacing.md,
    fontSize: 16,
    color: colors.text,
  },
  button: {
    height: 48,
    borderRadius: radius.sm,
    backgroundColor: colors.primary,
    alignItems: 'center',
    justifyContent: 'center',
  },
  disabled: { opacity: 0.5 },
  buttonText: { color: colors.onPrimary, fontSize: 16, fontWeight: '600' },
  link: { color: colors.primary, fontSize: 15, fontWeight: '600', textAlign: 'center' },
  error: { color: colors.danger, fontSize: 14 },
});
