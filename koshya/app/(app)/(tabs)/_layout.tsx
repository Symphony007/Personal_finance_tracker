import React, { useState, useCallback, useEffect } from 'react';
import { View, StyleSheet } from 'react-native';
import { withLayoutContext } from 'expo-router';
import {
  createMaterialTopTabNavigator,
  MaterialTopTabNavigationOptions,
  MaterialTopTabNavigationEventMap,
} from '@react-navigation/material-top-tabs';
import { ParamListBase, TabNavigationState } from '@react-navigation/native';
import { TabBar } from '../../../src/components/TabBar';
import { ProfileSheet } from '../../../src/components/ProfileSheet';
import {
  ProfileSheetContext,
} from '../../../src/components/ProfileSheetContext';
import {
  PagerLockProvider,
  usePagerLock,
} from '../../../src/context/PagerLockContext';
import { colors } from '../../../src/design/theme';

const { Navigator } = createMaterialTopTabNavigator();

export const MaterialTopTabs = withLayoutContext(Navigator);

function TabsLayoutInner() {
  const [profileOpen, setProfileOpen] = useState(false);
  const { swipeEnabled, setSheetLocked } = usePagerLock();

  const openProfile = useCallback(() => {
    setProfileOpen(true);
  }, []);

  const closeProfile = useCallback(() => {
    setProfileOpen(false);
  }, []);

  // When profile sheet is open, lock pager swipe
  useEffect(() => {
    setSheetLocked(profileOpen);
  }, [profileOpen, setSheetLocked]);

  return (
    <ProfileSheetContext.Provider
      value={{
        openProfile,
        closeProfile,
        isProfileOpen: profileOpen,
      }}
    >
      <View style={styles.container}>
        <MaterialTopTabs
          tabBar={(props) => <TabBar {...props} />}
          tabBarPosition="bottom"
          screenOptions={{
            swipeEnabled,
            lazy: true,
            lazyPreloadDistance: 1,
            animationEnabled: true,
          }}
        >
          <MaterialTopTabs.Screen
            name="home"
            options={{
              title: 'Home',
            }}
          />
          <MaterialTopTabs.Screen
            name="spending"
            options={{
              title: 'Spending',
            }}
          />
          <MaterialTopTabs.Screen
            name="portfolio"
            options={{
              title: 'Portfolio',
            }}
          />
          <MaterialTopTabs.Screen
            name="insights"
            options={{
              title: 'Insights',
            }}
          />
        </MaterialTopTabs>

        {/* ProfileSheet is rendered after the Tabs tree so it overlays the tab bar and pager */}
        <ProfileSheet visible={profileOpen} onClose={closeProfile} />
      </View>
    </ProfileSheetContext.Provider>
  );
}

export default function TabsLayout() {
  return (
    <PagerLockProvider>
      <TabsLayoutInner />
    </PagerLockProvider>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: colors.bg,
  },
});
