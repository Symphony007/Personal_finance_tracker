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
  const { swipeEnabled, setSheetLocked, registerPager } = usePagerLock();

  useEffect(() => {
    registerPager(pagerRef.current);
    return () => registerPager(null);
  }, [registerPager]);

  const prevPageRef = useRef(0);

  // Staged mounting: Home is mounted immediately. Other pages mount sequentially
  // after the first frame and interactions (~250ms apart). Never in response to a swipe.
  const [mountedPages, setMountedPages] = useState<Record<number, boolean>>({
    0: true,
  });

  useEffect(() => {
    let isCancelled = false;
    let timer1: ReturnType<typeof setTimeout> | null = null;
    let timer2: ReturnType<typeof setTimeout> | null = null;
    let timer3: ReturnType<typeof setTimeout> | null = null;

    // After first frame and interactions, mount remaining pages sequentially (~250ms apart)
    const rafId = requestAnimationFrame(() => {
      // Stage 1: mount Spending (~250ms after first frame)
      timer1 = setTimeout(() => {
        if (isCancelled) return;
        setMountedPages((prev) => ({ ...prev, 1: true }));

        // Stage 2: mount Portfolio (~250ms later)
        timer2 = setTimeout(() => {
          if (isCancelled) return;
          setMountedPages((prev) => ({ ...prev, 2: true }));

          // Stage 3: mount Insights (~250ms later)
          timer3 = setTimeout(() => {
            if (isCancelled) return;
            setMountedPages((prev) => ({ ...prev, 3: true }));
          }, 250);
        }, 250);
      }, 250);
    });

    return () => {
      isCancelled = true;
      cancelAnimationFrame(rafId);
      if (timer1) clearTimeout(timer1);
      if (timer2) clearTimeout(timer2);
      if (timer3) clearTimeout(timer3);
    };
  }, []);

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

  const renderPages = useMemo(
    () => [
      <View key="page-home" style={styles.page}>
        {shouldMount(0) ? <HomeScreen isFocused={currentPage === 0} /> : null}
      </View>,
      <View key="page-spending" style={styles.page}>
        {shouldMount(1) ? <SpendingScreen isFocused={currentPage === 1} /> : null}
      </View>,
      <View key="page-portfolio" style={styles.page}>
        {shouldMount(2) ? <PortfolioScreen isFocused={currentPage === 2} /> : null}
      </View>,
      <View key="page-insights" style={styles.page}>
        {shouldMount(3) ? <InsightsScreen isFocused={currentPage === 3} /> : null}
      </View>,
    ],
    [shouldMount, currentPage]
  );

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
            offscreenPageLimit={1}
            overScrollMode="never"
            overdrag={false}
            keyboardDismissMode="on-drag"
            scrollEnabled={swipeEnabled}
            onPageScroll={onPageScroll}
            onPageSelected={handlePageSelected}
          >
            {renderPages}
          </AnimatedPagerView>
        ) : (
          <View style={styles.pager}>
            {renderPages[currentPage]}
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
