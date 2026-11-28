import React, { useState, useRef, useEffect, memo } from 'react';
import {
  View,
  TextInput,
  Pressable,
  StyleSheet,
  StyleProp,
  ViewStyle,
  KeyboardTypeOptions,
  ReturnKeyTypeOptions,
} from 'react-native';
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withTiming,
  useReducedMotion,
} from 'react-native-reanimated';
import {
  colors,
  space,
  fonts,
  type,
  duration,
  easeOut,
  minTouch,
  componentSizes,
} from '../design/theme';
import { Text } from './Text';

export interface TextFieldProps {
  label: string;
  value: string;
  onChangeText: (text: string) => void;
  secure?: boolean;
  keyboardType?: KeyboardTypeOptions;
  autoCapitalize?: 'none' | 'sentences' | 'words' | 'characters';
  autoComplete?: any;
  textContentType?: any;
  returnKeyType?: ReturnKeyTypeOptions;
  onSubmitEditing?: () => void;
  onFocus?: () => void;
  onBlur?: () => void;
  maxLength?: number;
  error?: string;
  helper?: string;
  inputRef?: React.ComponentPropsWithRef<typeof TextInput>['ref'];
  style?: StyleProp<ViewStyle>;
}

export const TextField = memo(function TextField({
  label,
  value,
  onChangeText,
  secure = false,
  keyboardType,
  autoCapitalize = 'none',
  autoComplete,
  textContentType,
  returnKeyType,
  onSubmitEditing,
  onFocus,
  onBlur,
  maxLength,
  error,
  helper,
  inputRef,
  style,
}: TextFieldProps) {
  const [isFocused, setIsFocused] = useState(false);
  const [showPassword, setShowPassword] = useState(false);

  const focusAnim = useSharedValue(0);
  const reducedMotion = useReducedMotion();

  useEffect(() => {
    if (isFocused || !!error) {
      if (reducedMotion) {
        focusAnim.value = 1;
      } else {
        focusAnim.value = withTiming(1, {
          duration: duration.base,
          easing: easeOut,
        });
      }
    } else {
      if (reducedMotion) {
        focusAnim.value = 0;
      } else {
        focusAnim.value = withTiming(0, {
          duration: duration.base,
          easing: easeOut,
        });
      }
    }
  }, [isFocused, !!error, reducedMotion]);

  const animatedLineStyle = useAnimatedStyle(() => ({
    transform: [{ scaleX: focusAnim.value }],
  }));

  const activeLineColor = error ? colors.negative : colors.text2;

  return (
    <View style={[styles.container, style]}>
      <Text variant="label" color="text2" style={styles.label}>
        {label}
      </Text>

      <View style={styles.inputRow}>
        <TextInput
          ref={inputRef}
          value={value}
          onChangeText={onChangeText}
          secureTextEntry={secure && !showPassword}
          keyboardType={keyboardType}
          autoCapitalize={autoCapitalize}
          autoComplete={autoComplete}
          textContentType={textContentType}
          returnKeyType={returnKeyType}
          onSubmitEditing={onSubmitEditing}
          onFocus={() => {
            setIsFocused(true);
            onFocus?.();
          }}
          onBlur={() => {
            setIsFocused(false);
            onBlur?.();
          }}
          maxLength={maxLength}
          placeholderTextColor={colors.text3}
          selectionColor={colors.accent}
          style={styles.input}
        />

        {secure && (
          <Pressable
            onPress={() => setShowPassword((prev) => !prev)}
            accessibilityRole="button"
            accessibilityLabel={showPassword ? 'Hide password' : 'Show password'}
            style={styles.toggleButton}
          >
            <Text variant="label" color="text2">
              {showPassword ? 'Hide' : 'Show'}
            </Text>
          </Pressable>
        )}
      </View>

      {/* Static hairline */}
      <View style={styles.hairline} />

      {/* Animated active/error line */}
      <Animated.View
        style={[
          styles.activeLine,
          { backgroundColor: activeLineColor },
          animatedLineStyle,
        ]}
      />

      {/* Helper or error message */}
      {error ? (
        <Text
          variant="caption"
          color="negative"
          accessibilityLiveRegion="polite"
          style={styles.message}
        >
          {error}
        </Text>
      ) : helper ? (
        <Text variant="caption" color="text2" style={styles.message}>
          {helper}
        </Text>
      ) : null}
    </View>
  );
});

const styles = StyleSheet.create({
  container: {
    width: '100%',
    marginBottom: space.lg,
  },
  label: {
    marginBottom: space.xs,
  },
  inputRow: {
    flexDirection: 'row',
    alignItems: 'center',
    minHeight: minTouch,
  },
  input: {
    flex: 1,
    fontFamily: fonts.regular,
    fontSize: type.body.fontSize,
    lineHeight: type.body.lineHeight,
    color: colors.text1,
    paddingVertical: space.sm,
    paddingHorizontal: 0,
  },
  toggleButton: {
    minWidth: minTouch,
    minHeight: minTouch,
    alignItems: 'center',
    justifyContent: 'center',
    paddingHorizontal: space.sm,
  },
  hairline: {
    height: componentSizes.dividerHeight,
    backgroundColor: colors.line,
    width: '100%',
  },
  activeLine: {
    height: componentSizes.dividerHeight,
    position: 'absolute',
    bottom: 0,
    left: 0,
    right: 0,
    transformOrigin: 'left',
  },
  message: {
    marginTop: space.xs,
  },
});
