import React, { useState } from 'react';
import { View, StyleSheet, Pressable, ScrollView } from 'react-native';
import { useRouter } from 'expo-router';
import {
  colors,
  space,
  gutter,
  componentSizes,
} from '../design/theme';
import { Text } from './Text';
import { Avatar } from './Avatar';
import { Divider } from './Divider';
import { Toggle } from './Toggle';
import { Sheet } from './Sheet';
import { useAuth } from '../auth/AuthContext';

// Wired to real settings in later stages

export interface ProfileSheetProps {
  visible: boolean;
  onClose: () => void;
}

export function ProfileSheet({ visible, onClose }: ProfileSheetProps) {
  const router = useRouter();
  const { profile, signOut } = useAuth();

  // Local state for settings toggles (retains state while sheet is mounted)
  const [appLock, setAppLock] = useState(false);
  const [aiCategorisation, setAiCategorisation] = useState(false);

  const handleOpenGallery = () => {
    onClose();
    router.push('/gallery');
  };

  const handleSignOut = async () => {
    onClose();
    await signOut();
  };

  const sheetHeader = (
    <View style={styles.headerContainer}>
      <View style={styles.avatarWrapper}>
        <Avatar name={profile?.name} size="large" />
      </View>
      <Text variant="heading" color="text1" style={styles.nameText}>
        {profile?.name ?? 'Friend'}
      </Text>
      <Text variant="caption" color="text2" style={styles.emailText}>
        {profile?.email ?? 'friend@koshya.local'}
      </Text>
      <Divider style={styles.headerDivider} />
    </View>
  );

  return (
    <Sheet visible={visible} onClose={onClose} header={sheetHeader}>
      <ScrollView
        showsVerticalScrollIndicator={false}
        contentContainerStyle={styles.scrollContent}
      >
        {/* Settings rows */}
        <View style={styles.settingsRow}>
          <Text variant="body" color="text1">
            Backup and sync
          </Text>
          <Text variant="body" color="text2">
            Not set up yet
          </Text>
        </View>
        <Divider />

        <View style={styles.settingsRow}>
          <Text variant="body" color="text1">
            Export data
          </Text>
          <Text variant="body" color="text2">
            Coming soon
          </Text>
        </View>
        <Divider />

        <View style={styles.settingsRow}>
          <Text variant="body" color="text1">
            Currency
          </Text>
          <Text variant="body" color="text2">
            Indian rupee
          </Text>
        </View>
        <Divider />

        <View style={styles.settingsRow}>
          <Text variant="body" color="text1">
            App lock
          </Text>
          <Toggle
            value={appLock}
            onValueChange={setAppLock}
            accessibilityLabel="Toggle app lock"
          />
        </View>
        <Divider />

        <View style={styles.settingsRow}>
          <Text variant="body" color="text1">
            AI categorisation
          </Text>
          <Toggle
            value={aiCategorisation}
            onValueChange={setAiCategorisation}
            accessibilityLabel="Toggle AI categorisation"
          />
        </View>
        <Text variant="caption" color="text2" style={styles.aiHelperText}>
          Sends only the note text of entries it cannot place itself.
        </Text>
        <Divider />

        {/* In __DEV__ only: Design gallery link */}
        {__DEV__ && (
          <>
            <Pressable
              onPress={handleOpenGallery}
              accessibilityRole="button"
              accessibilityLabel="Open design gallery"
              style={styles.settingsRow}
            >
              <Text variant="body" color="text1">
                Design gallery
              </Text>
            </Pressable>
            <Divider />
          </>
        )}

        {/* Sign out */}
        <Pressable
          onPress={handleSignOut}
          accessibilityRole="button"
          accessibilityLabel="Sign out"
          style={styles.settingsRow}
        >
          <Text variant="body" color="negative">
            Sign out
          </Text>
        </Pressable>

        {/* Footer */}
        <View style={styles.footerContainer}>
          <Text variant="caption" color="text3">
            Koshya 0.1
          </Text>
        </View>
      </ScrollView>
    </Sheet>
  );
}

const styles = StyleSheet.create({
  headerContainer: {
    alignItems: 'center',
    paddingHorizontal: gutter,
    paddingTop: space.xs,
  },
  avatarWrapper: {
    marginBottom: space.sm,
  },
  nameText: {
    textAlign: 'center',
  },
  emailText: {
    textAlign: 'center',
    marginTop: space.xs,
  },
  headerDivider: {
    marginTop: space.lg,
    width: '100%',
  },
  scrollContent: {
    paddingHorizontal: gutter,
    paddingBottom: space.xl,
  },
  settingsRow: {
    minHeight: componentSizes.rowMinHeight,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: space.md,
  },
  aiHelperText: {
    marginTop: -space.xs,
    marginBottom: space.md,
  },
  footerContainer: {
    alignItems: 'center',
    paddingTop: space.xl,
    paddingBottom: space.md,
  },
});
