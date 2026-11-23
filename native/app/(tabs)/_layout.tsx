/**
 * Tabs layout.
 * Hosts the 120fps UI-thread SwipeableTabsPager with real-time 1:1 finger tracking,
 * zero JS bridge latency, and instant spring snapping.
 */

import React from 'react'
import { SwipeableTabsPager } from '../../src/components/SwipeableTabsPager'

export default function TabsLayout() {
  return <SwipeableTabsPager />
}
