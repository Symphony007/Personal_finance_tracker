import React, { useState, useRef, useEffect, useCallback, useMemo } from 'react';
import {
  View,
  StyleSheet,
  Animated,
  BackHandler,
} from 'react-native';
import PagerView from 'react-native-pager-view';
import * as Haptics from '../utils/haptics';
import { TabBar } from './TabBar';
import { ProfileSheet } from './ProfileSheet';
import { ProfileSheetContext } from './ProfileSheetContext';
import { useDebugFlags } from '../dev/debugFlags';
import {
  PagerLockProvider,
  usePagerLock,
} from '../context/PagerLockContext';
import HomeScreen from '../features/home/HomeScreen';
import SpendingScreen from '../features/spending/SpendingScreen';
import PortfolioScreen from '../features/portfolio/PortfolioScreen';
import InsightsScreen from '../features/insights/InsightsScreen';
import { colors } from '../design/theme';

const AnimatedPagerView = Animated.createAnimatedComponent(PagerView);

function PagerShellInner() {
  const pagerRef = useRef<PagerView>(null);
  const { flags, recordPageChange } = useDebugFlags();
  const [currentPage, setCurrentPage] = useState(0);
  const [profileOpen, setProfileOpen] = useState(false);
  const { swipeEnabled, setSheetLocked } = usePagerLock();

  const prevPageRef = useRef(0);

  // Lazy mounting: start with page 0 mounted; mount adjacent pages on demand; never unmount
  const [mountedPages, setMountedPages] = useState<Record<number, boolean>>({
    0: true,
    1: true, // Also mount Spending so swipe is immediate
  });

  useEffect(() => {
    setMountedPages((prev) => {
      const updated = { ...prev };
      for (let p = Math.max(0, currentPage - 1); p <= Math.min(3, currentPage + 1); p++) {
        updated[p] = true;
      }
      return updated;
    });
  }, [currentPage]);

  // Haptic feedback once per page change and update crash marker
  useEffect(() => {
    const pageNames = ['Home', 'Spending', 'Portfolio', 'Insights'];
    recordPageChange(pageNames[currentPage] ?? 'Unknown');

    if (prevPageRef.current !== currentPage) {
      Haptics.selectionAsync();
      prevPageRef.current = currentPage;
    }
  }, [currentPage, recordPageChange]);

  // Android hardware back button: if not on Home, go to Home and consume event
  useEffect(() => {
    const backHandler = BackHandler.addEventListener('hardwareBackPress', () => {
      if (currentPage !== 0) {
        pagerRef.current?.setPage(0);
        return true;
      }
      return false;
    });
    return () => backHandler.remove();
  }, [currentPage]);

  // When profile sheet is open, lock pager swipe
  useEffect(() => {
    setSheetLocked(profileOpen);
  }, [profileOpen, setSheetLocked]);

  const openProfile = useCallback(() => {
    setProfileOpen(true);
  }, []);

  const closeProfile = useCallback(() => {
    setProfileOpen(false);
  }, []);

  // Pager scroll animations: native driver tracking
  const scrollOffset = useRef(new Animated.Value(0)).current;
  const scrollPosition = useRef(new Animated.Value(0)).current;
  const staticPosition = useRef(new Animated.Value(0)).current;

  useEffect(() => {
    if (!flags.pager) {
      staticPosition.setValue(currentPage);
    }
  }, [flags.pager, currentPage, staticPosition]);

  const onPageScroll = useMemo(() => {
    return Animated.event(
      [
        {
          nativeEvent: {
            position: scrollPosition,
            offset: scrollOffset,
          },
        },
      ],
      { useNativeDriver: true }
    );
  }, [scrollPosition, scrollOffset]);

  const progress = useMemo(() => {
    if (!flags.pager) {
      return staticPosition;
    }
    return Animated.add(scrollPosition, scrollOffset);
  }, [flags.pager, staticPosition, scrollPosition, scrollOffset]);

  const handlePageSelected = useCallback((e: any) => {
    const newPage = e.nativeEvent.position;
    setCurrentPage(newPage);
  }, []);

  const handleTabPress = useCallback((index: number) => {
    if (flags.pager) {
      pagerRef.current?.setPage(index);
    } else {
      setCurrentPage(index);
    }
  }, [flags.pager]);

  const shouldMount = useCallback((pageIndex: number) => {
    if (!flags.keepPagesMounted) {
      return currentPage === pageIndex;
    }
    return mountedPages[pageIndex] ?? false;
  }, [flags.keepPagesMounted, currentPage, mountedPages]);

  const renderPages = () => [
    <View key="page-home" style={styles.page}>
      {shouldMount(0) ? <HomeScreen /> : null}
    </View>,
    <View key="page-spending" style={styles.page}>
      {shouldMount(1) ? <SpendingScreen /> : null}
    </View>,
    <View key="page-portfolio" style={styles.page}>
      {shouldMount(2) ? <PortfolioScreen /> : null}
    </View>,
    <View key="page-insights" style={styles.page}>
      {shouldMount(3) ? <InsightsScreen /> : null}
    </View>,
  ];

  return (
    <ProfileSheetContext.Provider
      value={{
        openProfile,
        closeProfile,
        isProfileOpen: profileOpen,
      }}
    >
      <View style={styles.container}>
        {flags.pager ? (
          <AnimatedPagerView
            ref={pagerRef}
            style={styles.pager}
            initialPage={0}
            scrollEnabled={swipeEnabled}
            onPageScroll={onPageScroll}
            onPageSelected={handlePageSelected}
            overdrag={false}
          >
            {renderPages()}
          </AnimatedPagerView>
        ) : (
          <View style={styles.pager}>
            {renderPages()[currentPage]}
          </View>
        )}

        {/* Floating bottom TabBar */}
        <TabBar
          currentIndex={currentPage}
          position={progress}
          onTabPress={handleTabPress}
        />

        {/* ProfileSheet rendered after pager so it overlays the tab bar */}
        <ProfileSheet visible={profileOpen} onClose={closeProfile} />
      </View>
    </ProfileSheetContext.Provider>
  );
}

export function PagerShell() {
  return (
    <PagerLockProvider>
      <PagerShellInner />
    </PagerLockProvider>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: colors.bg,
  },
  pager: {
    flex: 1,
  },
  page: {
    flex: 1,
  },
});
