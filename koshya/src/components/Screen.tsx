import React from 'react';
import { View, ScrollView, StyleSheet, StyleProp, ViewStyle } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { colors, gutter, space } from '../design/theme';

export interface ScreenProps {
  children: React.ReactNode;
  scroll?: boolean;
  style?: StyleProp<ViewStyle>;
  contentContainerStyle?: StyleProp<ViewStyle>;
}

export function Screen({
  children,
  scroll = false,
  style,
  contentContainerStyle,
}: ScreenProps) {
  const insets = useSafeAreaInsets();

  // A5: Outer container has paddingTop = insets.top so scroll content clips cleanly
  // at the status bar boundary and never touches the system clock or icons.
  if (scroll) {
    return (
      <View style={[styles.root, { paddingTop: insets.top }, style]}>
        <ScrollView
          style={styles.root}
          contentContainerStyle={[
            {
              paddingHorizontal: gutter,
              paddingBottom: insets.bottom + space.xl,
            },
            contentContainerStyle,
          ]}
          showsVerticalScrollIndicator={false}
          keyboardShouldPersistTaps="handled"
        >
          {children}
        </ScrollView>
        {insets.bottom > 0 && (
          <View
            pointerEvents="none"
            style={[styles.bottomCover, { height: insets.bottom }]}
          />
        )}
      </View>
    );
  }

  // Fixed (non-scroll) variant pads bottom by the bottom inset
  return (
    <View
      style={[
        styles.root,
        {
          paddingTop: insets.top,
          paddingBottom: insets.bottom,
          paddingHorizontal: gutter,
        },
        style,
      ]}
    >
      {children}
    </View>
  );
}

const styles = StyleSheet.create({
  root: {
    flex: 1,
    backgroundColor: colors.bg,
  },
  bottomCover: {
    position: 'absolute',
    bottom: 0,
    left: 0,
    right: 0,
    backgroundColor: colors.bg,
    zIndex: 1,
  },
});
