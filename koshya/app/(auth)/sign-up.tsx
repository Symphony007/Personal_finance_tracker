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
import { isValidEmail, isValidPassword, isValidName } from '../../src/utils/validation';

export default function SignUpScreen() {
  const router = useRouter();
  const { signUp } = useAuth();

  const [name, setName] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [nameError, setNameError] = useState<string | undefined>();
  const [emailError, setEmailError] = useState<string | undefined>();
  const [passwordError, setPasswordError] = useState<string | undefined>();
  const [isLoading, setIsLoading] = useState(false);

  const emailRef = useRef<React.ComponentRef<typeof TextInput>>(null);
  const passwordRef = useRef<React.ComponentRef<typeof TextInput>>(null);

  const handleSubmit = async () => {
    let hasError = false;

    if (!isValidName(name)) {
      setNameError('Enter your name.');
      hasError = true;
    } else {
      setNameError(undefined);
    }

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
      await signUp(name, email, password);
      router.replace('/(auth)/setup');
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
            Start your ledger
          </Text>
          <Text variant="body" color="text2" style={styles.subtitle}>
            Takes a minute. No cards, no fees.
          </Text>
        </Animated.View>

        <Animated.View
          entering={FadeInDown.duration(duration.base)
            .delay(120)
            .reduceMotion(ReduceMotion.System)}
          style={styles.form}
        >
          <TextField
            label="Name"
            value={name}
            onChangeText={(t) => {
              setName(t);
              if (nameError) setNameError(undefined);
            }}
            autoCapitalize="words"
            returnKeyType="next"
            onSubmitEditing={() => emailRef.current?.focus()}
            error={nameError}
          />

          <TextField
            inputRef={emailRef}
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
            helper="At least 8 characters."
            returnKeyType="done"
            onSubmitEditing={handleSubmit}
            error={passwordError}
          />

          <Text variant="caption" color="text2" style={styles.caption}>
            Your data stays on your phone. A private backup is kept in your account.
          </Text>

          <Button
            label="Create account"
            loadingLabel="Creating account…"
            loading={isLoading}
            variant="primary"
            onPress={handleSubmit}
            style={styles.submitButton}
          />

          <Button
            label="Already have an account? Sign in"
            variant="ghost"
            onPress={() => router.push('/(auth)/sign-in')}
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
  caption: {
    marginTop: space.xs,
    marginBottom: space.lg,
    lineHeight: 18,
  },
  submitButton: {
    width: '100%',
  },
  switchButton: {
    marginTop: space.sm,
    width: '100%',
  },
});
