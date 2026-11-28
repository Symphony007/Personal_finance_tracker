import React, { useState, useCallback } from 'react';
import { View, StyleSheet } from 'react-native';
import { Tabs } from 'expo-router';
import { TabBar } from '../../../src/components/TabBar';
import { ProfileSheet } from '../../../src/components/ProfileSheet';
import {
  ProfileSheetContext,
} from '../../../src/components/ProfileSheetContext';
import { colors } from '../../../src/design/theme';

export default function TabsLayout() {
  const [profileOpen, setProfileOpen] = useState(false);

  const openProfile = useCallback(() => {
    setProfileOpen(true);
  }, []);

  const closeProfile = useCallback(() => {
    setProfileOpen(false);
  }, []);

  return (
    <ProfileSheetContext.Provider
      value={{
        openProfile,
        closeProfile,
        isProfileOpen: profileOpen,
      }}
    >
      <View style={styles.container}>
        <Tabs
          tabBar={(props) => <TabBar {...props} />}
          screenOptions={{
            headerShown: false,
            tabBarStyle: {
              position: 'absolute',
              backgroundColor: 'transparent',
              borderTopWidth: 0,
              elevation: 0,
            },
            sceneStyle: { backgroundColor: colors.bg },
          }}
        >
          <Tabs.Screen
            name="home"
            options={{
              title: 'Home',
            }}
          />
          <Tabs.Screen
            name="spending"
            options={{
              title: 'Spending',
            }}
          />
          <Tabs.Screen
            name="portfolio"
            options={{
              title: 'Portfolio',
            }}
          />
          <Tabs.Screen
            name="insights"
            options={{
              title: 'Insights',
            }}
          />
        </Tabs>

        {/* ProfileSheet is rendered after the Tabs tree so it overlays the tab bar */}
        <ProfileSheet visible={profileOpen} onClose={closeProfile} />
      </View>
    </ProfileSheetContext.Provider>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: colors.bg,
  },
});
