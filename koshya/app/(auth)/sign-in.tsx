import React, { useState, useRef } from 'react';
import {
  View,
  StyleSheet,
  TextInput,
  KeyboardAvoidingView,
  Platform,
} from 'react-native';
import { useRouter } from 'expo-router';
import Animated, { FadeInDown, ReduceMotion } from 'react-native-reanimated';
import {
  space,
  duration,
} from '../../src/design/theme';
import { Screen } from '../../src/components/Screen';
import { Text } from '../../src/components/Text';
import { Button } from '../../src/components/Button';
import { TextField } from '../../src/components/TextField';
import { useAuth } from '../../src/auth/AuthContext';
import { isValidEmail, isValidPassword } from '../../src/utils/validation';

export default function SignInScreen() {
  const router = useRouter();
  const { signIn } = useAuth();

  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [emailError, setEmailError] = useState<string | undefined>();
  const [passwordError, setPasswordError] = useState<string | undefined>();
  const [isLoading, setIsLoading] = useState(false);

  const passwordRef = useRef<React.ComponentRef<typeof TextInput>>(null);

  const handleSubmit = async () => {
    let hasError = false;

    if (!isValidEmail(email)) {
      setEmailError('Enter a valid email address.');
      hasError = true;
    } else {
      setEmailError(undefined);
    }

    if (!isValidPassword(password)) {
      setPasswordError('Password must be at least 8 characters.');
      hasError = true;
    } else {
      setPasswordError(undefined);
    }

    if (hasError) return;

    try {
      setIsLoading(true);
      await signIn(email, password);
    } catch {
      // Ignored for fake auth
    } finally {
      setIsLoading(false);
    }
  };

  return (
    <KeyboardAvoidingView
      behavior={Platform.OS === 'ios' ? 'padding' : undefined}
      style={styles.keyboardRoot}
    >
      <Screen scroll>
        <Animated.View
          entering={FadeInDown.duration(duration.base)
            .delay(0)
            .reduceMotion(ReduceMotion.System)}
          style={styles.topNav}
        >
          <Button
            variant="ghost"
            label="Back"
            onPress={() => router.back()}
            style={styles.backButton}
          />
        </Animated.View>

        <Animated.View
          entering={FadeInDown.duration(duration.base)
            .delay(60)
            .reduceMotion(ReduceMotion.System)}
          style={styles.header}
        >
          <Text variant="title" color="text1">
            Welcome back
          </Text>
          <Text variant="body" color="text2" style={styles.subtitle}>
            Sign in to restore your ledger.
          </Text>
        </Animated.View>

        <Animated.View
          entering={FadeInDown.duration(duration.base)
            .delay(120)
            .reduceMotion(ReduceMotion.System)}
          style={styles.form}
        >
          <TextField
            label="Email"
            value={email}
            onChangeText={(t) => {
              setEmail(t);
              if (emailError) setEmailError(undefined);
            }}
            keyboardType="email-address"
            autoCapitalize="none"
            autoComplete="email"
            returnKeyType="next"
            onSubmitEditing={() => passwordRef.current?.focus()}
            error={emailError}
          />

          <TextField
            inputRef={passwordRef}
            label="Password"
            value={password}
            onChangeText={(t) => {
              setPassword(t);
              if (passwordError) setPasswordError(undefined);
            }}
            secure
            returnKeyType="done"
            onSubmitEditing={handleSubmit}
            error={passwordError}
          />

          <Button
            label="Sign in"
            loadingLabel="Signing in…"
            loading={isLoading}
            variant="primary"
            onPress={handleSubmit}
            style={styles.submitButton}
          />

          <Button
            label="New here? Create an account"
            variant="ghost"
            onPress={() => router.push('/(auth)/sign-up')}
            style={styles.switchButton}
          />
        </Animated.View>
      </Screen>
    </KeyboardAvoidingView>
  );
}

const styles = StyleSheet.create({
  keyboardRoot: {
    flex: 1,
  },
  topNav: {
    paddingTop: space.sm,
    paddingBottom: space.xs,
  },
  backButton: {
    alignSelf: 'flex-start',
    paddingHorizontal: 0,
  },
  header: {
    paddingTop: space.md,
    paddingBottom: space.xl,
  },
  subtitle: {
    marginTop: space.xs,
  },
  form: {
    paddingTop: space.sm,
  },
  submitButton: {
    marginTop: space.md,
    width: '100%',
  },
  switchButton: {
    marginTop: space.sm,
    width: '100%',
  },
});
